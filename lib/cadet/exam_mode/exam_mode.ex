defmodule Cadet.ExamMode do
  @moduledoc """
  Validates exam participation and records exam activity.
  """
  use Cadet, :context

  alias Cadet.Accounts.CourseRegistrations
  alias Cadet.ExamMode.Event

  @doc """
  Returns the student's selected official exam registration when it matches the course.
  """
  def authorize_course(user, course_id) do
    with {:ok, id} <- Ecto.Type.cast(:id, course_id),
         %{course_id: ^id} = registration <- CourseRegistrations.get_exam_mode_course(user) do
      {:ok, registration}
    else
      _ -> {:error, {:forbidden, ""}}
    end
  end

  @doc """
  Records a validated browser focus report for the student's selected exam course.
  """
  def record_focus_change(user, course_id, state, user_agent \\ nil)

  def record_focus_change(user, course_id, state, user_agent) when state in [0, 1] do
    with {:ok, registration} <- authorize_course(user, course_id) do
      event_type = if state == 0, do: :focus_lost, else: :focus_regained
      record_event(user.id, registration.course_id, event_type, user_agent)
    end
  end

  def record_focus_change(_user, _course_id, _state, _user_agent),
    do: {:error, {:forbidden, "Invalid user focus state"}}

  @doc """
  Persists a server-selected event after its caller has authorized the operation.
  """
  def record_event(user_id, course_id, event_type, user_agent \\ nil) do
    %Event{}
    |> Event.changeset(%{
      user_id: user_id,
      course_id: course_id,
      event_type: event_type,
      user_agent: user_agent
    })
    |> Repo.insert()
  end
end
