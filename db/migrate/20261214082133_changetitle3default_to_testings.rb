class Changetitle3defaultToTestings < ActiveRecord::Migration[8.1]
  def up
    change_column_default :testings, :title2,  "abc"
  end

  def down
    change_column_default :testings, :title2, "zxy"
  end
end
