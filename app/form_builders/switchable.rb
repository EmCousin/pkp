# frozen_string_literal: true

module Switchable
  SWITCH_LABEL_DEFAULT_CLASSES = %w[
    pt-0.5
  ].freeze

  SWITCH_INPUT_DEFAULT_CLASSES = %w[
    peer
    opacity-0
    h-0
    w-0
    z-[-1]
  ].freeze

  # Off track uses control (3.6:1 on white), on track brand-ink: brand on white is under the 3:1 minimum for controls.
  # The input is the focusable element, so the focus ring is drawn on the slider through peer-focus-visible.
  SWITCH_SLIDER_DEFAULT_CLASSES = %w[
    bg-control
    peer-checked:bg-brand-ink
    relative
    inline-flex
    flex-shrink-0
    h-6
    w-11
    border-2
    border-transparent
    rounded-full
    cursor-pointer
    transition-colors
    ease-in-out
    duration-200
    peer-focus-visible:outline
    peer-focus-visible:outline-[3px]
    peer-focus-visible:outline-offset-2
    peer-focus-visible:outline-brand-ink
    peer-disabled:cursor-not-allowed
    peer-disabled:opacity-50
    after:translate-x-0
    after:peer-checked:translate-x-5
    after:pointer-events-none
    after:inline-block
    after:h-5
    after:w-5
    after:rounded-full
    after:bg-white
    after:shadow
    after:transform
    after:ring-0
    after:transition
    after:ease-in-out
    after:duration-200
  ].freeze

  def switch(method, options = {}, checked_value = '1', unchecked_value = '0', &block)
    label_options = options.delete(:label_options) || {}

    options[:class] = class_names(SWITCH_INPUT_DEFAULT_CLASSES, options[:class])
    slider_class = options.delete(:slider_class)

    @template.tag.label class: class_names(SWITCH_LABEL_DEFAULT_CLASSES, label_options[:class]) do
      append_switch_input(method, options, checked_value, unchecked_value)
      append_switch_slider(slider_class, options[:aria])
      append_switch_content(block)
    end
  end

  private

  def append_switch_input(method, options, checked_value, unchecked_value)
    @template.concat(check_box(method, options, checked_value, unchecked_value))
  end

  def append_switch_slider(slider_class, aria)
    @template.concat(
      @template.tag.span(
        class: class_names(SWITCH_SLIDER_DEFAULT_CLASSES, slider_class),
        role: :switch,
        aria:
      )
    )
  end

  def append_switch_content(block)
    @template.concat(@template.capture(&block)) if block
  end

  def switch_label(label_name)
    @template.tag.span(class: 'text-sm font-medium text-ink') { label_name }
  end

  def switch_hint(hint)
    @template.tag.span(class: 'text-sm font-normal text-muted') { hint }
  end

  def switch_aria_options(label_name, hint, _method)
    aria_options ||= { disabled: false }
    aria_options[:labelledby] ||= label_name
    aria_options[:describedby] ||= hint

    aria_options
  end
end
