# frozen_string_literal: true

module Turso
  # Ruby の値と Hrana の値を相互に変換する
  module HranaValue
    module_function

    # 整数は JSON の数値だと桁落ちするため、文字列で送る決まりになっている
    def encode(value)
      case value
      when nil then {type: "null"}
      when Integer then {type: "integer", value: value.to_s}
      when Numeric then {type: "float", value: value.to_f}
      when ActiveModel::Type::Binary::Data then encode_blob(value.to_s)
      else
        text = value.to_s
        # sqlite3 gem と同じく、エンコーディングがバイナリの文字列は blob として扱う
        (text.encoding == Encoding::BINARY) ? encode_blob(text) : {type: "text", value: text}
      end
    end

    def encode_blob(bytes)
      {type: "blob", base64: [bytes].pack("m0")}
    end

    def decode(value)
      case value["type"]
      when "integer" then value["value"].to_i
      when "float" then value["value"].to_f
      when "text" then value["value"]
      when "blob" then value["base64"].unpack1("m")
      end
    end
  end
end
