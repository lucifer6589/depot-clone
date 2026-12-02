class BooksController < ApplicationController
  # This is a JSON-only practice endpoint, so no login is needed.
  allow_unauthenticated_access only: %i[ index show ]

  def index
    @books = bookstore_books.order(:title)
  end

  def show
    @book = bookstore_books.find(params.expect(:id))
  end

  private

    # Only the books created for the Query Interface guide (the old
    # associations-exercise book has no supplier/author).
    def bookstore_books
      Book.where.not(supplier_id: nil)
        .includes(:author, :supplier, reviews: :customer)
    end
end
