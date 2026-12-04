defmodule LineThreeSite.Engine do
  @moduledoc """
  NIF surface. The stubs are replaced at load time and their bodies exist
  so the module compiles. Missing artifacts fail loudly.
  """
  use Rustler, otp_app: :line_three_site, crate: "line_three_nif"

  @doc "A run handle, or `{:error, reason}` when the Rust backstop reject the config"
  def start_run(_config), do: :erlang.nif_error(:nif_not_loaded)

  @doc "Plays up to `rounds` rounds on a dirty CPU scheduler. Returns `%{rounds_done: n}`"
  def advance(_handle, _rounds), do: :erlang.nif_error(:nif_not_loaded)

  @doc "Every trial's trajectory as one little-endian float64 binary. Erlang is big-endian"
  def paths(_handle), do: :erlang.nif_error(:nif_not_loaded)

  @doc "The run's counter and totals as a map. Read after the last round"
  def summary(_handle), do: :erlang.nif_error(:nif_not_loaded)

  @doc """
  Decode one trial's trajectory without materializing the rest. `paths` stays a
  binary as far into the render path as possible.
  """
  def trial(paths, trial_index, checkpoints) do
    width = checkpoints * 8
    offset = trial_index * width
    <<_::binary-size(^offset), row::binary-size(^width), _::binary>> = paths
    for <<v::float-little-64 <- row>>, do: v
  end
end
