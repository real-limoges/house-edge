defmodule LineThreeSite.Engine.Run do
  @moduledoc """
  Drives a chunked run. Elixir owns the loop and the sweep task
  in `LineThreeSiteWeb.ChapterLive` calls it
  """
alias LineThreeSite.Engine

  @rounds_per_chunk 200_000

  @doc """
  `on_progress` is called between chunks with the fratcion done.
  Returning `:halt` abandons the run, which is the only cancellation
  point. A chunk already on the dirty scheduler runs to completion, no
  matter what the caller does.
  """
  def drive(handle, total_rounds, on_progress) do
    do_drive(handle, total_rounds, 0, on_progress)
  end

  defp do_drive(handle, total, done, _on_progress) when done >= total do
    {:ok, Engine.summary(handle)}
  end

  defp do_drive(handle, total, done, on_progress) do
    chunk = min(@rounds_per_chunk, total - done)
    %{rounds_done: _} = Engine.advance(handle, chunk)
    done = done + chunk

    case on_progress.(done / total) do
      :halt -> {:halted, done}
      _ -> do_drive(handle, total, done, on_progress)
    end
  end
end
