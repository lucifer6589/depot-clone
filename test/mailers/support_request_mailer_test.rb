require "test_helper"

class SupportRequestMailerTest < ActionMailer::TestCase
  test "respond" do
    support_request = SupportRequest.new(
      email: "customer@example.com",
      subject: "Need help",
      body: "I need help with my order.",
      response: "We will look into your issue."
    )

    mail = SupportRequestMailer.respond(support_request)

    assert_equal "Re: Need help", mail.subject
    assert_equal [ "customer@example.com" ], mail.to
    assert_equal [ "support@example.com" ], mail.from
    assert_match "We will look into your issue.", mail.body.encoded
    assert_match "I need help with my order.", mail.body.encoded
  end
end
