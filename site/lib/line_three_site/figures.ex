defmodule LineThreeSite.Figures do
  @moduledoc """
  Published per-chapter figures. Swept in at boot and held for the
  life of the node()
  """

  @chapters [:roulette, :baccarat, :blackjack, :craps, :parlays]

  @doc "The chapters"
  def chapters, do: @chapters

  @doc """
  Called from `Figures.Loader`. `:persistent_term.put/2` triggers a global
  GC scan of every process - * DO NOT PUT ON REQUEST PATH *
  """
  def load! do
    for chapter <- [:roulette, :baccarat, :blackjack, :craps, :parlays] do
      :persistent_term.put({__MODULE__, chapter}, compute(chapter))
    end

    :ok
  end

  @doc "Raises `ArgumentError` for a chapter that was never loaded"
  def get(chapter), do: :persistent_term.get({__MODULE__, chapter})

  # keys: :atoms is safe only because these files are checked in and never uploaded
  defp compute(chapter) do
    :line_three_site
    |> Application.app_dir("priv/figures/#{chapter}.json")
    |> File.read!()
    |> Jason.decode!(keys: :atoms)
  end
end
