# Sample data for the "A Bookstore Model Example" section of the
# Active Record Query Interface guide.
#
#   bin/rails runner db/seeds/bookstore.rb
#
# Safe to run more than once. It does not touch Depot's products, carts, or
# line items; it only fills in the bookstore tables and gives the existing
# orders a customer + status so the guide's order queries have data.

ActiveRecord::Base.transaction do
  suppliers = [
    "Pragmatic Bookshelf",
    "Addison-Wesley",
    "O'Reilly Media",
    "Prentice Hall",
    "MIT Press"
  ].to_h do |name|
    [ name, Supplier.find_or_create_by!(name: name) ]
  end

  author_for = lambda do |first_name, last_name|
    Author.find_or_initialize_by(first_name: first_name, last_name: last_name).tap do |author|
      author.name = "#{first_name} #{last_name}"
      author.save!
    end
  end

  authors = {
    "Dave Thomas" => author_for.call("Dave", "Thomas"),
    "Andy Hunt" => author_for.call("Andy", "Hunt"),
    "Sam Ruby" => author_for.call("Sam", "Ruby"),
    "Martin Fowler" => author_for.call("Martin", "Fowler"),
    "Kent Beck" => author_for.call("Kent", "Beck"),
    "Barbara Liskov" => author_for.call("Barbara", "Liskov"),
    "Erich Gamma" => author_for.call("Erich", "Gamma"),
    "Frederick Brooks" => author_for.call("Frederick", "Brooks"),
    "Robert Martin" => author_for.call("Robert", "Martin"),
    "Russ Olsen" => author_for.call("Russ", "Olsen"),
    "Donald Knuth" => author_for.call("Donald", "Knuth"),
    "Harold Abelson" => author_for.call("Harold", "Abelson")
  }

  book_rows = [
    { title: "Programming Ruby 3.3", author: "Dave Thomas", supplier: "Pragmatic Bookshelf", out_of_print: false, year_published: 2023, price: 33.95 },
    { title: "The Pragmatic Programmer", author: "Andy Hunt", supplier: "Addison-Wesley", out_of_print: false, year_published: 1999, price: 49.95 },
    { title: "Agile Web Development with Rails 8", author: "Sam Ruby", supplier: "Pragmatic Bookshelf", out_of_print: false, year_published: 2024, price: 45.95 },
    { title: "Refactoring", author: "Martin Fowler", supplier: "Addison-Wesley", out_of_print: false, year_published: 2018, price: 59.95 },
    { title: "Test-Driven Development", author: "Kent Beck", supplier: "Addison-Wesley", out_of_print: true, year_published: 2002, price: 39.95 },
    { title: "Abstraction and Specification in Program Development", author: "Barbara Liskov", supplier: "Addison-Wesley", out_of_print: true, year_published: 1986, price: 120.00 },
    { title: "Design Patterns", author: "Erich Gamma", supplier: "Addison-Wesley", out_of_print: true, year_published: 1994, price: 54.95 },
    { title: "The Mythical Man-Month", author: "Frederick Brooks", supplier: "Addison-Wesley", out_of_print: true, year_published: 1975, price: 34.95 },
    { title: "Clean Code", author: "Robert Martin", supplier: "Prentice Hall", out_of_print: false, year_published: 2008, price: 42.95 },
    { title: "Eloquent Ruby", author: "Russ Olsen", supplier: "Addison-Wesley", out_of_print: false, year_published: 2011, price: 39.95 },
    { title: "The Art of Computer Programming, Vol. 1", author: "Donald Knuth", supplier: "Addison-Wesley", out_of_print: true, year_published: 1968, price: 650.00 },
    { title: "Structure and Interpretation of Computer Programs", author: "Harold Abelson", supplier: "MIT Press", out_of_print: true, year_published: 1985, price: 55.00 }
  ]

  books = book_rows.map do |row|
    Book.find_or_initialize_by(title: row[:title]).tap do |book|
      book.author = authors.fetch(row[:author])
      book.writer = book.author
      book.supplier = suppliers.fetch(row[:supplier])
      book.out_of_print = row[:out_of_print]
      book.year_published = row[:year_published]
      book.price = row[:price]
      book.save!
    end
  end

  # Explicit IDs match the ones used in the guide's examples.
  customer_rows = [
    { id: 1, first_name: "Lifo", last_name: "Lifo", email: "lifo@example.com", visits: 1, orders_count: 1, locked: false },
    { id: 2, first_name: "Fifo", last_name: "Fifo", email: "fifo@example.com", visits: 2, orders_count: 2, locked: false },
    { id: 3, first_name: "Filo", last_name: "Filo", email: "filo@example.com", visits: 3, orders_count: 3, locked: false },
    { id: 4, first_name: "Joe", last_name: "Smith", email: "joe@example.com", visits: 4, orders_count: 4, locked: false },
    { id: 10, first_name: "Ryan", last_name: "Bates", email: "ryan@example.com", visits: 10, orders_count: 10, locked: false },
    { id: 25, first_name: "Bhumi", last_name: "Patel", email: "bhumi@example.com", visits: 25, orders_count: 5, locked: false },
    { id: 220, first_name: "Sara", last_name: "Kim", email: "sara@example.com", visits: 220, orders_count: 20, locked: false },
    { id: 221, first_name: "Russel", last_name: "Lee", email: "russel@example.com", visits: 221, orders_count: 21, locked: true }
  ]

  customers = customer_rows.map do |row|
    Customer.find_or_initialize_by(id: row[:id]).tap do |customer|
      customer.assign_attributes(row)
      customer.save!
    end
  end

  # The explicit IDs above do not advance PostgreSQL's sequence.
  ActiveRecord::Base.connection.reset_pk_sequence!("customers")

  statuses = %i[shipped being_packed complete cancelled]
  orders = Order.order(:id).to_a

  orders.each_with_index do |order, index|
    order.update_columns(
      customer_id: customers[index % customers.size].id,
      status: Order.statuses.fetch(statuses[index % statuses.size].to_s)
    )
  end

  # Give each order a couple of books through the books_orders join table.
  orders.each_with_index do |order, index|
    order.books = [
      books[index % books.size],
      books[(index + 3) % books.size]
    ].uniq
  end

  review_rows = [
    { title: "Programming Ruby 3.3", customer: "Lifo", body: "A friendly tour of Ruby.", state: :published },
    { title: "Programming Ruby 3.3", customer: "Ryan", body: "Useful reference.", state: :published },
    { title: "The Pragmatic Programmer", customer: "Fifo", body: "Changed how I write code.", state: :published },
    { title: "The Pragmatic Programmer", customer: "Bhumi", body: "Still relevant.", state: :published },
    { title: "Agile Web Development with Rails 8", customer: "Filo", body: "Great Rails walkthrough.", state: :published },
    { title: "Refactoring", customer: "Joe", body: "The catalog is gold.", state: :published },
    { title: "Test-Driven Development", customer: "Sara", body: "A classic.", state: :published },
    { title: "Abstraction and Specification in Program Development", customer: "Russel", body: "Dense but rewarding.", state: :not_reviewed },
    { title: "Design Patterns", customer: "Lifo", body: "Helpful vocabulary.", state: :published },
    { title: "The Mythical Man-Month", customer: "Ryan", body: "Still true.", state: :published },
    { title: "Clean Code", customer: "Bhumi", body: "Practical advice.", state: :hidden },
    { title: "The Art of Computer Programming, Vol. 1", customer: "Sara", body: "A lifetime of reading.", state: :not_reviewed }
  ]

  review_rows.each do |row|
    book = Book.find_by!(title: row[:title])
    customer = Customer.find_by!(first_name: row[:customer])

    Review.find_or_initialize_by(book: book, customer: customer, body: row[:body]).tap do |review|
      review.state = row[:state]
      review.save!
    end
  end
end

puts "Bookstore sample data ready:"
puts "  Authors:   #{Author.count}"
puts "  Suppliers: #{Supplier.count}"
puts "  Books:     #{Book.count}"
puts "  Customers: #{Customer.count}"
puts "  Orders:    #{Order.count}"
puts "  Reviews:   #{Review.count}"
