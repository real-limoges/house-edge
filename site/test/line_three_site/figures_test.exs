defmodule LineThreeSite.FiguresTest do
  use ExUnit.Case, async: true

  alias LineThreeSite.Engine.Config
  alias LineThreeSite.Figures
  alias LineThreeSite.Figures.Runs

  test "every chapter's figures are loaded at boot" do
    for chapter <- Figures.chapters() do
      assert %{ledger: [_ | _], run: %{seed: seed}} = Figures.get(chapter)
      assert is_integer(seed)
    end
  end

  test "an unknown chapter raises an error rather than returning nil" do
    assert_raise ArgumentError, fn -> Figures.get(:keno) end
  end

  test "the page run carries the seed as two exact 32-bit halves" do
    %{config: config} = Runs.page_run(:roulette)
    [hi, lo] = Enum.slice(config, 9, 2)

    assert length(config) == 12
    assert hi < 2 ** 32 and lo < 2 ** 32
    assert hi * 2 ** 32 + lo == Figures.get(:roulette).run.seed
  end

  test "parlays have no page run until the wasm has game code" do
    assert Runs.page_run(:parlays) == nil
  end

  test "every chapter's sweep config passes validation" do
    for chapter <- Figures.chapters() do
      config = Runs.sweep_config(chapter, 1_000)

      assert config.trials == 1_000
      assert is_float(config.variant) and is_float(config.bankroll)
      assert Config.validate(config) == :ok
    end
  end
end
