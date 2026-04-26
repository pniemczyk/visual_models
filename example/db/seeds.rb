# frozen_string_literal: true

puts 'Seeding database...'

alice = User.create!(name: 'Alice Andersen', email: 'alice@example.com')
bob   = User.create!(name: 'Bob Brandt',     email: 'bob@example.com')
Admin.create!(name: 'Carol Chen', email: 'carol@example.com', role: 'superadmin')

rails_tag = Tag.create!(name: 'rails')
ruby_tag  = Tag.create!(name: 'ruby')
oss_tag   = Tag.create!(name: 'open-source')

post1 = Post.create!(
  user:   alice,
  title:  'Getting Started with Rails 8',
  body:   'Rails 8 ships with Solid Queue, Solid Cache, and Solid Cable out of the box...',
  status: 'published'
)
post1.tags << [rails_tag, ruby_tag]

post2 = Post.create!(
  user:   bob,
  title:  'Contributing to Open Source',
  body:   'Starting to contribute to open source can feel daunting...',
  status: 'published'
)
post2.tags << [oss_tag, ruby_tag]

_draft = Post.create!(
  user:   alice,
  title:  'Draft: Active Record Tips',
  body:   'Work in progress...',
  status: 'draft'
)

c1 = Comment.create!(post: post1, user: bob,   body: 'Great introduction!')
Comment.create!(post: post1, user: alice, body: 'Thanks for the kind words!', parent: c1)
Comment.create!(post: post2, user: alice, body: 'Agree — start small and iterate.')

Image.create!(imageable: post1, url: 'https://picsum.photos/seed/post1/800/400', alt: 'Rails 8 cover')
Image.create!(imageable: alice, url: 'https://picsum.photos/seed/alice/200/200', alt: 'Alice avatar')

sub_alice = Billing::Subscription.create!(user: alice, plan: 'pro',    status: 'active')
sub_bob   = Billing::Subscription.create!(user: bob,   plan: 'starter', status: 'active')

Billing::Invoice.create!(subscription: sub_alice, amount_cents: 2900, issued_on: 1.month.ago.to_date, status: 'paid')
Billing::Invoice.create!(subscription: sub_alice, amount_cents: 2900, issued_on: Date.current,         status: 'pending')
Billing::Invoice.create!(subscription: sub_bob,   amount_cents:  900, issued_on: 1.month.ago.to_date, status: 'paid')

puts "Done: #{User.count} users, #{Post.count} posts, #{Tag.count} tags, #{Comment.count} comments"
