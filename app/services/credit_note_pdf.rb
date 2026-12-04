# frozen_string_literal: true

# Credit note ("avoir") for a subscription invoiced outside Pennylane.
# Company details come from config/company.yml, client details from the member.
class CreditNotePdf
  include ActionView::Helpers::NumberHelper

  def initialize(subscription:, amount:, issued_at: Time.current)
    @subscription = subscription
    @member = subscription.member
    @amount = amount
    @issued_at = issued_at
    @number = "CN-#{subscription.id}-#{issued_at.strftime('%Y%m%d%H%M%S')}"
  end

  attr_reader :number

  def filename
    "avoir-#{number}.pdf"
  end

  def render
    PdfGenerator.setup_document do |pdf|
      add_title(pdf)
      add_company(pdf)
      add_client(pdf)
      add_lines(pdf)
      add_footer(pdf)
    end.render
  end

  private

  attr_reader :subscription, :member, :amount, :issued_at

  def company
    Rails.application.config.company
  end

  def add_title(pdf)
    pdf.move_down 20
    pdf.text 'AVOIR', size: 22, style: :bold
    pdf.text "N° #{number}"
    pdf.move_down 20
  end

  def add_company(pdf)
    pdf.text company[:name], size: 14, style: :bold
    pdf.text company[:address]
    pdf.text "SIRET : #{company[:siret]}"
    pdf.text company[:email]
    pdf.move_down 20
  end

  def add_client(pdf)
    pdf.text 'Client', size: 14, style: :bold
    client_lines.each { |line| pdf.text line }
    pdf.move_down 20
  end

  def client_lines
    [member.full_name, member.address, [member.zip_code, member.city].compact_blank.join(' '), member.email].compact_blank
  end

  def add_lines(pdf)
    add_table(pdf, [%w[Description Montant], ["Avoir sur : #{subscription.description}", euros(amount)]])
    pdf.move_down 20
    pdf.text "Total : #{euros(amount)}", align: :right, size: 16, style: :bold
  end

  def add_table(pdf, rows)
    pdf.table(rows, width: pdf.bounds.width, column_widths: { 1 => 100 }) do
      cells.padding = [12, 6]
      cells.borders = [:bottom]
      row(0).font_style = :bold
      column(1).align = :right
    end
  end

  def add_footer(pdf)
    pdf.move_down 40
    pdf.text "Date : #{I18n.l(issued_at.to_date, format: :long)}", align: :right
  end

  def euros(value)
    number_to_currency(value, unit: '€', separator: ',', delimiter: ' ', format: '%n %u', locale: :fr)
  end
end
