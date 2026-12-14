class Changetitle3defaultToCdeToTestings < ActiveRecord::Migration[8.1]
  def change
    change_column_default :testings, :title2, from: "abc", to: "cde"
  end
end
