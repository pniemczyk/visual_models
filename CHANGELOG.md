# Changelog

## [0.1.0] — 2026-04-26

- Initial release.
- Introspects `ApplicationRecord` (and optionally `ActiveModel` classes) at runtime.
- Renders a D3 force-directed graph of model associations:
  - `belongs_to`, `has_one`, `has_many`, `has_many :through`, `has_and_belongs_to_many`
  - Polymorphic associations (rendered as a single dashed link to a virtual `<polymorphic>` target)
  - STI inheritance lines
- Card nodes show class name, table name, columns, and virtual ActiveModel attributes.
- Click a node to highlight its neighbourhood and open a side panel with the full association list and validations.
- Search, zoom, fit-to-screen, drag-to-rearrange, position persistence in `localStorage`.
- Optional HTTP Basic Auth.
- Multiple "scopes" can be configured and shown as tabs.
- **Multi-database awareness** — each node carries its `database.yml` connection name; the badge appears on the header when the graph spans more than one connection. The default `base_class` is now `nil`, meaning visual_models walks `ActiveRecord::Base.descendants` directly — `ApplicationRecord`, `AuditRecord`, `AnalyticsRecord`, and any other `connects_to`-driven abstract base are picked up automatically. Pass a string or array to `c.base_class` to restrict.
- **Database VIEW detection** — models backed by a view (not a table) get a dashed info-coloured border, a `VIEW` tag, and the `view` pill in the side panel.
- **Polymorphic candidate resolution** — clicking the virtual `<polymorphic:assoc>` node opens a side panel listing every model that declares the inverse `as: :assoc`, with a contextual warning when 0 or 1 candidates are found. The pill node picks up a yellow / red border for 1 / 0 candidates respectively.
