# Seed the app's sample data. Safe to run repeatedly with `bin/rails db:seed`.

products = [
  {
    title: "Programming Ruby 3.3 (5th Edition)",
    description: "<p><em>The Pragmatic Programmers' Guide</em> A comprehensive guide to Ruby 3.3.</p>",
    price: 33.95,
    image: "ruby5.jpg"
  },
  {
    title: "Rails Scales!",
    description: "<p><em>Practical Techniques for Performance and Growth</em> Learn how Rails applications grow.</p>",
    price: 30.95,
    image: "cprpo.jpg"
  },
  {
    title: "Modern Front-End Development for Rails, Second Edition",
    description: "<p><em>Hotwire, Stimulus, Turbo, and React</em> Build engaging Rails interfaces.</p>",
    price: 28.95,
    image: "nrclient2.jpg"
  }
]

products = products.map do |attributes|
  product = Product.find_or_initialize_by(title: attributes[:title])
  product.assign_attributes(attributes.except(:image))
  unless product.image.attached?
    image_path = Rails.root.join("db", "images", attributes[:image])
    product.image.attach(io: File.open(image_path), filename: attributes[:image])
  end
  product.save!
  product
end

# Create orders before loading the bookstore sample, which associates any
# existing orders with its customers and books.
orders = [
  { name: "Avery Johnson", address: "10 Main Street, Portland", email: "avery@example.com", pay_type: "Credit card" },
  { name: "Jordan Lee", address: "25 Oak Avenue, Seattle", email: "jordan@example.com", pay_type: "Check" }
].map do |attributes|
  Order.find_or_create_by!(email: attributes[:email]) { |order| order.assign_attributes(attributes) }
end

load Rails.root.join("db", "seeds", "bookstore.rb")

cart = Cart.first_or_create!
products.each_with_index do |product, index|
  LineItem.find_or_create_by!(cart: cart, product: product) { |item| item.quantity = index + 1 }
end

orders.each_with_index do |order, index|
  product = products[index % products.length]
  LineItem.find_or_create_by!(order: order, product: product) { |item| item.quantity = index + 1 }
end

root_category = Category.find_or_create_by!(name: "Books")
Category.find_or_create_by!(name: "Programming", parent: root_category)
Category.find_or_create_by!(name: "Web Development", parent: root_category)

User.find_or_create_by!(email_address: "admin@example.com") do |user|
  user.name = "Admin"
  user.password = "password123"
  user.password_confirmation = "password123"
end
user = User.find_by!(email_address: "admin@example.com")
Session.find_or_create_by!(user: user, ip_address: "127.0.0.1") do |session|
  session.user_agent = "Seeded sample session"
end

SupportRequest.find_or_create_by!(email: "help@example.com", subject: "Sample support request") do |request|
  request.body = "I have a question about my order."
  request.order = orders.first
  request.response = "We received your request and will follow up shortly."
end

Comment.find_or_create_by!(commentable: products.first, body: "A useful Ruby reference.")
Comment.find_or_create_by!(commentable: orders.first, body: "Please include gift wrapping.")

message = Message.find_or_create_by!(subject: "Welcome", body: "Welcome to the sample app.")
note = Note.find_or_create_by!(content: "Remember to review the sample data.")
Entry.find_or_create_by!(entryable: message)
Entry.find_or_create_by!(entryable: note)

[
  { type: "Car", color: "blue", price: 24000 },
  { type: "Bicycle", color: "red", price: 850 },
  { type: "Motorcycle", color: "black", price: 7200 }
].each do |attributes|
  Vehicle.find_or_create_by!(type: attributes[:type], color: attributes[:color]) do |vehicle|
    vehicle.price = attributes[:price]
  end
end

[
  { name: "Ruby basics", title: "Getting started", title2: "cde", ass1: "first", title4: "sample", title5: "one", title6: "alpha", products_id: products[0].id },
  { name: "Rails basics", title: "Building an app", title2: "cde", ass1: "second", title4: "sample", title5: "two", title6: "beta", products_id: products[1].id }
].each do |attributes|
  Testing.find_or_create_by!(name: attributes[:name]) do |record|
    record.assign_attributes(attributes)
  end
end

puts "Sample data ready: #{Product.count} products, #{Order.count} orders, #{Book.count} books, #{User.count} users."
