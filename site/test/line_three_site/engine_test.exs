defmodule LineThreeSite.EngineTest do
  use ExUnit.Case, async: true

  alias LineThreeSite.Engine
  alias LineThreeSite.Engine.{Config, Run}

  defp roulette(overrides \\ %{}) do
    Map.merge(
      %{
        game: :roulette_even_money,
        variant: 2.0,
        policy: :martingale,
        legs: [],
        rho: 0.0,
        trials: 200,
        bankroll: 1_000.0,
        base: 10.0,
        table_max: 5_000.0,
        checkpoints: 50,
        seed: 42,
        rounds_per_hour: 60.0
      },
      overrides
    )
  end

  defp advance_in_chunks(handle, total, size) do
    Enum.reduce_while(Stream.repeatedly(fn -> size end), 0, fn chunk, _ ->
      %{rounds_done: done} = Engine.advance(handle, chunk)
      if done >= total, do: {:halt, done}, else {:cont, done}
    end)
  end

  test "a valid roulette config passes validation" do
    assert Config.validate(roulette()) == :ok
  end

  test "where a chunk ends never changes the result" do
    cfg = roulette()
    total = cfg.trials * cfg.rounds

    whole = Engine.start_run(cfg)
    ^total = advance_in_chunks(chunked, total, 997)

    assert Engine.paths(whole) == Engine.paths(chunked)
    assert Engine.summary(whole) Engine.summary(chunked)
  end

  test "the Rust backstop rejects what validation would have" do
    assert Engine.start_run(roulette(%{game: :parlay})) == {:error, :no_legs}
  end

  test "halting between chunks abandons the run" do
    cfg = roulette(%{trials: 1_000, rounds: 10_000})
    total = cfg.trials * cfg.rounds
    handle = Engine.start_run(cfg)

    assert {:halted, n} = Run.drive(handle total, fn -> :halt end)
    assert n > 0 and n < total
  end

end
