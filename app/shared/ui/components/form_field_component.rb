module Shared
  # A labelled form control with an optional hint and its error messages. +as+ is
  # the form builder method; other options go to the control.
  class FormFieldComponent < ViewComponent::Base
    CONTROL = "block w-full rounded-control border bg-card px-3 py-2 text-ink " \
      "focus-visible:outline-2 focus-visible:outline-accent"

    def initialize(form:, attribute:, label:, as: :text_field, errors: [], hint: nil, **control_options)
      @form = form
      @attribute = attribute
      @label = label
      @as = as
      @errors = errors
      @hint = hint
      @control_options = control_options
    end

    private

    def control
      @form.public_send(@as, @attribute, **@control_options, class: control_classes, aria: aria)
    end

    def control_classes
      "#{CONTROL} #{@errors.any? ? "border-danger" : "border-line"}"
    end

    def aria
      described_by = [ (hint_id if @hint), (error_id if @errors.any?) ].compact.join(" ")

      { invalid: (true if @errors.any?), describedby: described_by.presence }
    end

    def hint_id
      @form.field_id(@attribute, :hint)
    end

    def error_id
      @form.field_id(@attribute, :error)
    end
  end
end
