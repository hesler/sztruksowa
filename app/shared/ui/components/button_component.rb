module Shared
  # Anything that looks like a button: a <button>, a link (+href+), or a one-button
  # form for another HTTP method (+href+ and +method+). The content is the label.
  class ButtonComponent < ViewComponent::Base
    BASE = "inline-flex cursor-pointer items-center justify-center rounded-control border px-4 py-2 " \
      "text-sm font-medium focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-accent"

    VARIANTS = {
      primary: "border-accent bg-accent text-on-accent hover:bg-accent-strong",
      secondary: "border-line bg-card text-ink hover:bg-surface",
      danger: "border-line bg-card text-danger hover:bg-danger-soft"
    }.freeze

    def initialize(variant: :primary, type: :button, href: nil, method: nil, **attributes)
      @classes = "#{BASE} #{VARIANTS.fetch(variant)}"
      @type = type
      @href = href
      @method = method
      @attributes = attributes
    end

    def call
      if @method
        button_to(@href, method: @method, class: @classes, **@attributes) { content }
      elsif @href
        link_to(@href, class: @classes, **@attributes) { content }
      else
        tag.button(content, type: @type, class: @classes, **@attributes)
      end
    end
  end
end
