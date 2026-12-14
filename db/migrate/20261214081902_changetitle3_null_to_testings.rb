class Changetitle3NullToTestings < ActiveRecord::Migration[8.1]
  def change
    change_column_null :testings, :title2, false
  end
end
