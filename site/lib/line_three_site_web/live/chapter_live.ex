defmodule LineThreeSiteWeb.ChapterLive do
  use LineThreeSiteWeb, :live_view

  alias LineThreeSite.{Engine, Figures}
  alias LineThreeSite.Engine.{Config, Run}
  alias LineThreeSite.Figures.Runs

  # Server bounds on a sweep. Min/Max for slider are merely a hint, not a check
  @trials_min 1_000
  @trials_max 100_000

  @impl true
  def mount(_params, _session, socket) do
    chapters = Figures.chapters()

    {:ok,
     assign(socket,
       chapters: chapters,
       figures: Map.new(chapters, &{&1, Figures.get(&1)}),
       page_runs: Map.new(chapters, &{&1, Runs.page_run(&1)}),
       trials_min: @trials_min,
       trials_max: @trials_max,
       sweep: nil
     )}
  end

  @impl true
  def handle_event("sweep", %{"chapter" => chapter, "trials" => trials}, socket) do
    # New requests supersede the running one.
    socket = cancel_inflight(socket)

    with {:ok, chapter} <- parse_chapter(chapter),
         {:ok, trials} <- parse_trials(trials),
         config = Runs.sweep_config(chapter, trials),
         :ok <- Config.validate(config) do
      {:noreply, start_sweep(socket, chapter, config)}
    else
      {:error, reason} ->
        {:noreply, put_flash(socket, :error, "Invalid sweep: #{inspect(reason)}")}
    end
  end

  # async_nolink so simulation crash doesn't crash the page. Must handle
  # :DOWN explicitly (which I like anyway)
  @impl true
  def handle_info({ref, result}, %{assigns: %{sweep: %{task: %Task{ref: ref}} = sweep}} = socket) do
    Process.demonitor(ref, [:flush])
    socket = assign(socket, sweep: nil)

    case result do
      {:ok, summary} ->
        payload = %{chapter: Atom.to_string(sweep.chapter), trials: sweep.trials, summary: summary}
        {:noreply, push_event(socket, "sweep:result", payload)}

      {:error, reason} ->
        {:noreply, put_flash(socket, :error, "Simulation refused: #{inspect(reason)}")}
    end
  end

  def handle_info({:DOWN, ref, :process, _pid, reason}, %{assigns: %{sweep: %{task: %Task{ref: ref}}}} = socket) do
    {:noreply, socket |> assign(sweep: nil) |> put_flash(:error, "Simulation failed: #{inspect(reason)}")}
  end

  def handle_info({:sweep_progress, token, fraction}, %{assigns: %{sweep: %{token: token} = sweep}} = socket) do
    payload = %{chapter: Atom.to_string(sweep.chapter), fraction: fraction}
    {:noreply, push_event(socket, "sweep:progress", payload)}
  end

  # Progress in the mailbox for a cancelled sweep
  def handle_info({:sweep_progress, _stale_token, _fraction}, socket), do: {:noreply, socket}

  defp start_sweep(socket, chapter, config) do
    parent = self()
    token = make_ref()

    # `Run.drive/3` cancels if it gets :halt. The task isn't linked to the page
    # so this check makes sure it doesn't outlive a closed tab
    on_progress = fn fraction ->
      if Process.alive?(parent) do
        send(parent, {:sweep_progress, token, fraction})
        :cont
      else
        :halt
      end
    end

    task =
      Task.Supervisor.async_nolink(LineThreeSite.TaskSupervisor, fn ->
        case Engine.start_run(config) do
          {:error, reason} -> {:error, reason}
          handle -> Run.drive(handle, config.trials * config.rounds, on_progress)
        end
      end)

    assign(socket, sweep: %{task: task, token: token, chapter: chapter, trials: config.trials})
  end

  defp cancel_inflight(%{assigns: %{sweep: %{task: task}}} = socket) do
    Task.shutdown(task, :brutal_kill)
    assign(socket, sweep: nil)
  end

  defp cancel_inflight(socket), do: socket

  defp parse_chapter(name) do
    case Enum.find(Figures.chapters(), &(Atom.to_string(&1) == name)) do
      nil -> {:error, :unknown_chapter}
      chapter -> {:ok, chapter}
    end
  end

  defp parse_trials(value) do
    case Integer.parse(value) do
      {trials, ""} -> {:ok, trials |> max(@trials_min) |> min(@trials_max)}
      _ -> {:error, :trials_not_an_integer}
    end
  end
end
