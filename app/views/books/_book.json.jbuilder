json.extract! book, :id, :title, :year_published, :price, :out_of_print

# A field that is not a database column.
json.availability book.out_of_print ? "out of print" : "in print"

json.author book.author, partial: "books/author", as: :author
json.supplier book.supplier, partial: "books/supplier", as: :supplier
json.reviews book.reviews, partial: "books/review", as: :review

json.url book_url(id: book.id, format: :json)
