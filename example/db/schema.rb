# frozen_string_literal: true

ActiveRecord::Schema[8.0].define(version: 2024_01_01_000001) do
  create_table :users do |t|
    t.string :name,         null: false
    t.string :email,        null: false
    t.string :type
    t.string :role
    t.timestamps
  end
  add_index :users, :email, unique: true
  add_index :users, :type

  create_table :posts do |t|
    t.references :user,   null: false, foreign_key: true
    t.string  :title,     null: false
    t.text    :body,      null: false
    t.string  :status,    null: false, default: 'draft'
    t.timestamps
  end
  add_index :posts, :status

  create_table :comments do |t|
    t.references :post,   null: false, foreign_key: true
    t.references :user,   null: false, foreign_key: true
    t.integer    :parent_id
    t.text       :body,   null: false
    t.timestamps
  end
  add_index :comments, :parent_id

  create_table :tags do |t|
    t.string :name, null: false
    t.timestamps
  end
  add_index :tags, :name, unique: true

  create_table :post_tags do |t|
    t.references :post, null: false, foreign_key: true
    t.references :tag,  null: false, foreign_key: true
    t.timestamps
  end
  add_index :post_tags, %i[post_id tag_id], unique: true

  create_table :images do |t|
    t.string  :url,            null: false
    t.string  :alt,            null: false
    t.string  :imageable_type, null: false
    t.integer :imageable_id,   null: false
    t.timestamps
  end
  add_index :images, %i[imageable_type imageable_id]

  create_table :billing_subscriptions do |t|
    t.references :user, null: false, foreign_key: true
    t.string :plan,     null: false, default: 'free'
    t.string :status,   null: false, default: 'active'
    t.date   :trial_ends_on
    t.timestamps
  end

  create_table :billing_invoices do |t|
    t.references :subscription, null: false,
                                foreign_key: { to_table: :billing_subscriptions }
    t.integer :amount_cents,    null: false, default: 0
    t.date    :issued_on,       null: false
    t.string  :status,          null: false, default: 'pending'
    t.timestamps
  end
end
