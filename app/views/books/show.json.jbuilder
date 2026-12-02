json.partial! "books/book", book: @book

json.more_from_supplier @book.supplier.books.where.not(id: @book.id).limit(3) do |other|
  json.id other.id
  json.title other.title
  json.url book_url(id: other.id, format: :json)
end
