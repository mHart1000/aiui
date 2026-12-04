module Api
  class ProjectsController < ApplicationController
    before_action :authenticate_api_user!

    def index
      render json: {
        projects: current_api_user.projects.order(:name, :id).map { |project| serialize(project) },
        limits: {
          name: Project::MAX_NAME_LENGTH,
          description: Project::MAX_DESCRIPTION_LENGTH,
          context_file_bytes: ProjectContextFileProcessor::MAX_BYTES,
          context_file_text: ProjectContextFileProcessor::MAX_TEXT_CHARS
        }
      }
    end

    def create
      project = current_api_user.projects.new(project_params)
      return render_validation_errors(project) unless project.valid?

      apply_context_files(project)
      save_project(project, :created)
    rescue ProjectContextFileProcessor::Error => e
      render json: { errors: [ e.message ] }, status: :unprocessable_entity
    end

    def update
      project = current_api_user.projects.find(params[:id])
      project.assign_attributes(project_params)
      return render_validation_errors(project) unless project.valid?

      apply_context_files(project)
      save_project(project, :ok)
    rescue ProjectContextFileProcessor::Error => e
      render json: { errors: [ e.message ] }, status: :unprocessable_entity
    end

    def destroy
      current_api_user.projects.find(params[:id]).destroy!
      head :no_content
    end

    private

    def save_project(project, status)
      if project.save
        render json: serialize(project), status: status
      else
        render json: { errors: project.errors.full_messages }, status: :unprocessable_entity
      end
    end

    def render_validation_errors(project)
      render json: { errors: project.errors.full_messages }, status: :unprocessable_entity
    end

    def serialize(project)
      project.as_json(only: [ :id, :name, :description, :skill_ids, :pi_mode, :repo_path, :pi_model ]).merge(
        context_files: project.context_file_sources.map { |source|
          { id: source.fetch("id"), filename: source.fetch("filename"), text_chars: source.fetch("text").length }
        }
      )
    end

    def project_params
      permitted = params.require(:project).permit(:name, :description, :pi_mode, :repo_path, :pi_model, skill_ids: [])
      permitted[:skill_ids] = Array(permitted[:skill_ids]).reject(&:blank?) if permitted.key?(:skill_ids)
      permitted
    end

    def apply_context_files(project)
      processed = Array(params.dig(:project, :context_files)).reject(&:blank?).map do |upload|
        ProjectContextFileProcessor.call(upload: upload)
      end
      removed_ids = Array(params.dig(:project, :remove_context_file_ids)).reject(&:blank?).map(&:to_s)
      retained = project.context_file_sources.reject { |source| removed_ids.include?(source["id"].to_s) }
      added = processed.map do |file|
        { "id" => SecureRandom.uuid, "filename" => file.filename, "text" => file.text }
      end
      project.context_file_sources = retained + added
    end
  end
end
