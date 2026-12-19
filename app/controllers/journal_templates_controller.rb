class JournalTemplatesController < ApplicationController
  before_action :set_journal_template, only: %i[edit update destroy]

  def index
    @journal_templates = JournalTemplate.includes(:lines).order(:name)
  end

  def new
    @journal_template = build_template
  end

  def create
    @journal_template = JournalTemplate.new(journal_template_params)
    if @journal_template.save
      redirect_to journal_templates_path, notice: "Template was successfully created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @journal_template.update(journal_template_params)
      redirect_to journal_templates_path, notice: "Template was successfully updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @journal_template.destroy
    redirect_to journal_templates_path, notice: "Template was successfully deleted.", status: :see_other
  end

  private
  def set_journal_template
    @journal_template = JournalTemplate.find(params[:id])
  end

  # "Save as template" passes from_transaction_id; the lookup is the
  # workspace-scoped JournalTransaction, so another workspace's id 404s.
  def build_template
    if params[:from_transaction_id].present?
      JournalTemplate.from_transaction(JournalTransaction.find(params[:from_transaction_id]))
    else
      JournalTemplate.new.tap { |template| 2.times { template.lines.build } }
    end
  end

  def journal_template_params
    params.require(:journal_template).permit(:name, :payee, :description,
      lines_attributes: [ :id, :account_id, :project_id, :entry_type, :amount, :description, :_destroy ])
  end
end
