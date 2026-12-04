defmodule LineThreeSite.Engine.Config do
  @moduledoc """
  `LineThreeSite.Engine.start_run/1` decodes and validates this.

  Validation happens here. Invalid input reaches an assert inside the engine
  constructor. Asserts reaching the NIF boundary is a panic.

  Erlang floats cannot be NaN or infinite, so checks are sign + range.
  """

  @keys ~w(game variant policy legs rho trials rounds bankroll base table_max
   checkpoints seed rounds_per_hour)a

  @games ~w(roulette_straight_up roulette_even_money baccarat_banker baccarat_player
   craps_any_seven craps_pass_line blackjack parlay)a

  @policies ~w(flat martingale fibonacci dalembert)a

  @doc "Reject anything that would trip an assert on the other side."
  def validate(cfg) when is_map(cfg) do
    case @keys -- Map.keys(cfg) do
      [] -> validate_values(cfg)
      missing -> {:error, {:missing_keys, missing}}
    end
  end

  defp validate_values(%{game: game, policy: policy} = cfg) do
    cond do
      game not in @games -> {:error, {:unknown_game, game}}
      policy not in @policies -> {:error, {:unknown_policy, policy}}
      Enum.any?([cfg.trials, cfg.rounds, cfg.checkpoints], &(&1 <= 0)) -> {:error, :empty_run}
      cfg.variant < 0 -> {:error, :negative_variant}
      cfg.rounds_per_hour <= 0 -> {:error, :bad_rate}
      game == :parlay -> validate_parlay(cfg)
      true -> :ok
    end
  end

  defp validate_parlay(%{legs: legs, rho: rho}) do
    cond do
      legs == [] -> {:error, :no_legs}
      Enum.any?(legs, &(&1 <= 0 or &1 >= 1)) -> {:error, :leg_probability_out_of_range}
      rho < 0 or rho >= 1 -> {:error, :rho_out_of_range}
      true -> :ok
    end
  end
end
