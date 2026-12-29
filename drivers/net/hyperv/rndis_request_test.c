// SPDX-License-Identifier: GPL-2.0-only
/*
 * Author: Emerson Busson
 * Email: emersonbusson@gmail.com
 * GitHub: https://github.com/emersonbusson
 * LinkedIn: https://www.linkedin.com/in/emersonbusson
 * Source: https://github.com/emersonbusson/WSL2-Linux-Kernel
 * File: drivers/net/hyperv/rndis_request_test.c
 */

#include <kunit/test.h>

/* The protocol uses 4 KiB units even on kernels with larger pages. */
static void rndis_request_layout_test(struct kunit *test)
{
	KUNIT_EXPECT_EQ(test, sizeof_field(struct rndis_request, request_ext),
			(size_t)HV_HYP_PAGE_SIZE);
	KUNIT_EXPECT_EQ(test, offsetofend(struct rndis_request, request_ext),
			offsetof(struct rndis_request, request_msg) +
			RNDIS_MAX_MSG_LEN);
	KUNIT_EXPECT_EQ(test, offsetofend(struct rndis_request, response_ext),
			offsetof(struct rndis_request, response_msg) +
			RNDIS_MAX_MSG_LEN);
}

static void rndis_request_lifetime_test(struct kunit *test)
{
	struct rndis_device dev = {};
	struct rndis_request *req;

	spin_lock_init(&dev.request_lock);
	INIT_LIST_HEAD(&dev.req_list);
	req = get_rndis_request(&dev, RNDIS_MSG_INIT, 0x20);
	KUNIT_ASSERT_NOT_NULL(test, req);
	KUNIT_EXPECT_TRUE(test, list_is_singular(&dev.req_list));
	KUNIT_EXPECT_EQ(test, req->request_msg.msg.set_req.req_id, 1U);
	KUNIT_EXPECT_EQ(test, req->request_ext[RNDIS_EXT_LEN - 1], 0);
	KUNIT_EXPECT_EQ(test, req->response_ext[RNDIS_EXT_LEN - 1], 0);
	put_rndis_request(&dev, req);
	KUNIT_EXPECT_TRUE(test, list_empty(&dev.req_list));
}

static void rndis_check_split(struct kunit *test, u8 *start)
{
	struct hv_page_buffer buf[2] = {};
	u32 count = 0;
	int ret;

	ret = rndis_build_page_buffers(start, 2, buf, ARRAY_SIZE(buf), &count);
	KUNIT_EXPECT_EQ(test, ret, 0);
	KUNIT_EXPECT_EQ(test, count, 2U);
	KUNIT_EXPECT_EQ(test, buf[0].offset, HV_HYP_PAGE_SIZE - 1);
	KUNIT_EXPECT_EQ(test, buf[0].len, 1U);
	KUNIT_EXPECT_EQ(test, buf[1].offset, 0U);
	KUNIT_EXPECT_EQ(test, buf[1].len, 1U);
	KUNIT_EXPECT_NE(test, buf[0].pfn, buf[1].pfn);

	/* A partial vector must never be published to the caller. */
	ret = rndis_build_page_buffers(start, 2, buf, 1, &count);
	KUNIT_EXPECT_EQ(test, ret, -E2BIG);
	KUNIT_EXPECT_EQ(test, count, 0U);
}

static void rndis_request_vmalloc_test(struct kunit *test)
{
	u8 *data = vzalloc(2 * PAGE_SIZE);

	KUNIT_ASSERT_NOT_NULL(test, data);
	rndis_check_split(test, data + HV_HYP_PAGE_SIZE - 1);
	if (PAGE_SIZE != HV_HYP_PAGE_SIZE)
		rndis_check_split(test, data + PAGE_SIZE - 1);
	vfree(data);
}

static struct kunit_case rndis_request_cases[] = {
	KUNIT_CASE(rndis_request_layout_test),
	KUNIT_CASE(rndis_request_lifetime_test),
	KUNIT_CASE(rndis_request_vmalloc_test),
	{}
};

static struct kunit_suite rndis_request_suite = {
	.name = "hv_netvsc_rndis",
	.test_cases = rndis_request_cases,
};

kunit_test_suite(rndis_request_suite);
