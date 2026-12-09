defmodule LineThreeSite.Figures.Runs do
  @moduledoc """
  Chapter's published run and worked over for two different runtimes.
  WASM Engine - flat config. NIF - map
  """
  import Bitwise

  alias LineThreeSite.Figures

  # Mirrors engine-wasm's game and policy codes (append only)
  # :parlay has no wasm (currently) so it's NIF-only
  @wasm_games [
    roulette_straight_up: 0,
    roulette_even_money: 1,
    baccarat_banker: 2,
    baccarat_player: 3,
    craps_any_seven: 4,
    craps_pass_line: 5,
    blackjack: 6
  ]
  @games Keyword.keys(@wasm_games) ++ [:parlay]
  @policies [flat: 0, martingale: 1, fibonacci: 2, dalembert: 3]

  @float_keys [:variant, :rho, :bankroll, :base, :table_max, :rounds_per_hour]

  @doc """
  Page-side run as `%{config: [12 numbers], trials: t, checkpoints: c}` or `nil`
  """
  def page_run(chapter) do
    run = published_run(chapter)

    case Keyword.fetch(@wasm_games, run.game) do
      {:ok, code} ->
        %{config: wasm_config(run, code), trials: run.trials, checkpoints: run.checkpoints}

      :error ->
        nil
    end
  end

  @doc "The published run as a NIF config map at the reader's trial count"
  def sweep_config(chapter, trials) do
    chapter |> published_run() |> Map.put(:trials, trials)
  end

  # JSON gives strings for names and integers for whole-number floats.
  # The NIF decodes atoms and refuses integers where it expects an f64.
  defp published_run(chapter) do
    Figures.get(chapter).run
    |> Map.put_new(:legs, [])
    |> Map.put_new(:rho, 0.0)
    |> Map.update!(:game, &known(&1, @games))
    |> Map.update!(:policy, &known(&1, Keyword.keys(@policies)))
    |> Map.update!(:legs, fn legs -> Enum.map(legs, &(&1 * 1.0)) end)
    |> Map.new(fn {key, value} ->
      if key in @float_keys, do: {key, value * 1.0}, else: {key, value}
    end)
  end

  defp known(name, atoms), do: Enum.find(atoms, &(Atom.to_string(&1) == name))

  # The seed comes across as two 32-bit halves because a u64 above 2^53 (mantissa)
  # doesn't survive as a JSON number or an f64
  defp wasm_config(run, game_code) do
    [
      game_code,
      run.variant,
      Keyword.fetch!(@policies, run.policy),
      run.trials,
      run.rounds,
      run.bankroll,
      run.base,
      run.table_max,
      run.checkpoints,
      run.seed >>> 32,
      run.seed &&& 0xFFFF_FFFF,
      run.rounds_per_hour
    ]
  end
end
