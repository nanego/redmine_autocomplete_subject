require "spec_helper"

describe AutocompletedFieldsController, :type => :controller do
  fixtures :users, :projects, :trackers, :enabled_modules, :members, :roles, :member_roles

  let(:project) { Project.find(1) }
  let(:manager) { Role.find(1) } # jsmith (user 2) is manager of project 1

  let(:params) do
    { autocomplete_pattern: { project_id: project.id },
      separator: "-",
      selected_fields: ["issue_tracker_id"] }
  end

  before do
    project.enabled_module_names = project.enabled_module_names | ["autocomplete_subject"]
    project.update!(autocomplete_separator: "/")
    @request.session[:user_id] = 2
  end

  it "updates the configuration when the user has the permission" do
    manager.add_permission!(:set_autocomplete_subject_pattern)

    post :update_by_project, params: params

    expect(response).to redirect_to(settings_project_path(id: project.identifier, tab: 'autocomplete_subject'))
    expect(project.reload.autocomplete_separator).to eq("-")
    expect(AutocompletedField.where(project_id: project.id).pluck(:field_name)).to eq(["issue_tracker_id"])
  end

  it "denies the update without the permission" do
    manager.remove_permission!(:set_autocomplete_subject_pattern)

    post :update_by_project, params: params

    expect(response).to have_http_status(403)
    expect(project.reload.autocomplete_separator).to eq("/")
  end

  it "denies the update when the module is disabled" do
    manager.add_permission!(:set_autocomplete_subject_pattern)
    project.enabled_module_names = project.enabled_module_names - ["autocomplete_subject"]

    post :update_by_project, params: params

    expect(response).to have_http_status(403)
    expect(project.reload.autocomplete_separator).to eq("/")
  end

  it "returns a 404 for an unknown project" do
    post :update_by_project, params: params.merge(autocomplete_pattern: { project_id: 999 })

    expect(response).to have_http_status(404)
  end
end
