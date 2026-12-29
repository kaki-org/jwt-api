# frozen_string_literal: true

# Emailのバリデーションを行う
class EmailValidator < ActiveModel::EachValidator
  MAX_LENGTH = 255

  def validate_each(record, attribute, value)
    # text length
    record.errors.add(attribute, :too_long, count: MAX_LENGTH) if value.length > MAX_LENGTH
    # format
    record.errors.add(attribute, :invalid) unless valid_format?(value)
    # uniqueness
    record.errors.add(attribute, :taken) if record.email_activated?
  end

  private

  # URI::MailTo::EMAIL_REGEXP（HTML の input type="email" と同じ規則）を基準に、
  # RFC 5322 の dot-atom で許されないローカル部のドット（先頭・末尾・連続）と、
  # ドットを含まないドメイン（localhost など）を追加で弾く
  def valid_format?(value)
    return false unless URI::MailTo::EMAIL_REGEXP.match?(value)

    local, domain = value.split("@", 2)
    return false if local.start_with?(".") || local.end_with?(".") || local.include?("..")

    domain.include?(".")
  end
end
