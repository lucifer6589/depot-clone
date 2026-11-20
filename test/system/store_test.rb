require_relative "../application_system_test_case"

class StoreTest < ApplicationSystemTestCase
  test "visiting the products page" do
    visit products_url
    assert_text "Sign in"
  end

  test "can add a product to the cart" do
    visit store_index_url

    click_button "Add to Cart", match: :first

    assert_text "Your Cart"
    assert_text "Rails Basics"
  end
end
