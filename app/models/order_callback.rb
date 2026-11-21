# A plain Ruby object used as a callback. It is not an Active Record model.
class OrderCallback
  # Normal callbacks call the method with the callback's name.
  def after_save(order)
    log("after_save", order)
  end

  # Transaction callbacks use kind_name. before_commit is registered with the
  # kind :before and the chain name :before_commit, so the method is
  # before_before_commit, not before_commit.
  def before_before_commit(order)
    log("before_before_commit", order)
  end

  def after_commit(order)
    log("after_commit", order)
  end

  def after_rollback(order)
    log("after_rollback", order)
  end

  private

  def log(event, order)
    Rails.logger.info(
      "[Order ##{order.id}] OBJECT #{event} " \
      "callback_object_id=#{object_id} order_object_id=#{order.object_id} " \
      "name=#{order.name.inspect}"
    )
  end
end
