defmodule LineThreeSite.Figures.Loader do
  @moduledoc """
  Supervisor child that loads the figures and steps aside.
  `start_link/1` runs sync, so every child after it starts with
  the figures in place
  """

  def child_spec(arg) do
    %{id: __MODULE__, start: {__MODULE__, :start_link, [arg]}, restart: :temporary}
  end

  def start_link(_arg) do
    :ok = LineThreeSite.Figures.load!()
    :ignore
  end
end
