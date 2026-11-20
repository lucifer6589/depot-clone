require "test_helper"

class SupportMailboxTest < ActionMailbox::TestCase
  test "we create a SupportRequest when we get a support email" do
    receive_inbound_email_from_mail(
      to: "support@example.com",
      from: "chris@somewhere.net",
      subject: "Need help",
      body: "I can't figure out how to check out!!"
    )

    support_request = SupportRequest.last

    assert_equal "chris@somewhere.net", support_request.email
    assert_equal "Need help", support_request.subject
    assert_equal "I can't figure out how to check out!!", support_request.body
    assert_nil support_request.order
  end

  test "we associate a SupportRequest with the customer's most recent order" do
    recent_order = orders(:another_one)
    older_order = orders(:one)
    non_customer_order = orders(:other_customer)

    receive_inbound_email_from_mail(
      to: "support@example.com",
      from: recent_order.email,
      subject: "Need help",
      body: "I need help with my order."
    )

    support_request = SupportRequest.last

    assert_equal recent_order, support_request.order
    assert_not_equal older_order, support_request.order
    assert_not_equal non_customer_order, support_request.order
  end
end
