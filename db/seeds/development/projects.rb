# frozen_string_literal: true

base_time = Time.zone.local(2021, 4, 1)

# users.rbで作成するユーザーだけを対象にする
seed_emails = Array.new(10) { |n| "user#{n}@example.com" }

User.where(email: seed_emails, activated: true).find_each do |user|
  # プロジェクトを持つユーザーには追加しない(再実行しても増えない)
  next if user.projects.exists?

  10.times do |n|
    number = n + 1
    time = base_time + (number * 6).hours
    user.projects.create!(name: "#{user.name} project #{number.to_s.rjust(2, "0")}", created_at: time, updated_at: time)
  end
end

puts "projects = #{Project.count}"
