//! Data behind the Chapters' published bets

use line_three_engine::controller::Round;
use line_three_engine::generators::{
    american_to_decimal, any_seven, baccarat_banker, locked_h17_strategy, roulette_even_money,
    roulette_straight_up, BjRules, Copula, Generator, IidTable, Shoe,
};
use line_three_engine::policies::Policy;
use line_three_engine::rng::Rng;

/// The per-trial seed mixing in `run_trials`.
const GOLDEN: u64 = 0x9E37_79B9_7F4A_7C15;

/// Keeps every shuffle seed distinct from every play seed, as in both runtimes.
const SHUFFLE_SALT: u64 = 1 << 63;

#[derive(Clone, Debug)]
pub enum Game {
    RouletteStraightUp {
        zeros: u32,
    },
    RouletteEvenMoney {
        zeros: u32,
    },
    BaccaratBanker,
    CrapsAnySeven,
    CrapsPassLine {
        odds_multiple: f64,
    },
    Blackjack {
        blackjack_pays: f64,
    },
    Parlay {
        p_wins: Vec<f64>,
        rho: f64,
        posted_odds: f64,
    },
}

pub enum Draw {
    Table(IidTable),
    Composite,
}

fn shuffle_seed(seed: u64, trial: u64) -> u64 {
    seed ^ (trial.wrapping_mul(GOLDEN) ^ SHUFFLE_SALT)
}

impl Game {
    pub fn name(&self) -> &'static str {
        match self {
            Game::RouletteStraightUp { .. } => "roulette_straight_up",
            Game::RouletteEvenMoney { .. } => "roulette_even_money",
            Game::BaccaratBanker => "baccarat_banker",
            Game::CrapsAnySeven => "craps_any_seven",
            Game::CrapsPassLine { .. } => "craps_pass_line",
            Game::Blackjack { .. } => "blackjack",
            Game::Parlay { .. } => "parlay",
        }
    }

    pub fn variant(&self) -> f64 {
        match self {
            Game::RouletteStraightUp { zeros } | Game::RouletteEvenMoney { zeros } => {
                f64::from(*zeros)
            }
            Game::BaccaratBanker | Game::CrapsAnySeven => 0.0,
            Game::CrapsPassLine { odds_multiple } => *odds_multiple,
            Game::Blackjack { blackjack_pays } => *blackjack_pays,
            Game::Parlay { posted_odds, .. } => american_to_decimal(*posted_odds) - 1.0,
        }
    }

    /// A fresh round for a trial
    pub fn round(&self, seed: u64, trial: u64) -> Round {
        match self {
            Game::RouletteStraightUp { zeros } => {
                Round::Single(Generator::Iid(roulette_straight_up(*zeros)))
            }
            Game::RouletteEvenMoney { zeros } => {
                Round::Single(Generator::Iid(roulette_even_money(*zeros)))
            }
            Game::BaccaratBanker => Round::Single(Generator::Iid(baccarat_banker())),
            Game::CrapsAnySeven => Round::Single(Generator::Iid(any_seven())),
            Game::CrapsPassLine { odds_multiple } => Round::CrapsPassLine {
                odds_multiple: *odds_multiple,
            },
            Game::Blackjack { blackjack_pays } => {
                let mut construction = Rng::seed(shuffle_seed(seed, trial));
                let rules = BjRules::locked(*blackjack_pays);
                let shoe = Shoe::new(rules, locked_h17_strategy(), &mut construction);
                Round::Single(Generator::Shoe(shoe))
            }
            Game::Parlay { p_wins, rho, .. } => Round::Single(Generator::Correlated(Copula::new(
                p_wins,
                *rho,
                self.variant(),
            ))),
        }
    }

    pub fn worst_loss(&self) -> f64 {
        match self {
            Game::RouletteStraightUp { .. }
            | Game::RouletteEvenMoney { .. }
            | Game::BaccaratBanker
            | Game::CrapsAnySeven
            | Game::Parlay { .. } => 1.0,
            Game::CrapsPassLine { odds_multiple } => 1.0 + odds_multiple,
            Game::Blackjack { .. } => 8.0, // four split hands, each doubled
        }
    }

    pub fn draw(&self) -> Draw {
        match self {
            Game::RouletteStraightUp { zeros } => Draw::Table(roulette_straight_up(*zeros)),
            Game::RouletteEvenMoney { zeros } => Draw::Table(roulette_even_money(*zeros)),
            Game::BaccaratBanker => Draw::Table(baccarat_banker()),
            Game::CrapsAnySeven => Draw::Table(any_seven()),
            Game::CrapsPassLine { .. } | Game::Blackjack { .. } | Game::Parlay { .. } => {
                Draw::Composite
            }
        }
    }
}

/// Published run's staking policy. Starts from 0 state
#[derive(Clone, Copy, Debug)]
pub enum Staking {
    Flat,
    Martingale,
}

impl Staking {
    pub fn name(self) -> &'static str {
        match self {
            Staking::Flat => "flat",
            Staking::Martingale => "martingale",
        }
    }

    pub fn fresh(self) -> Policy {
        match self {
            Staking::Flat => Policy::Flat,
            Staking::Martingale => Policy::Martingale { streak: 0 },
        }
    }
}

/// What the take is quoted against (an hour of rounds, a specific slip, ...)
#[derive(Clone, Copy, Debug)]
pub enum Exposure {
    Hour { stake: f64, rounds: u32 },
    Slip { stake: f64 },
}

impl Exposure {
    pub fn stake(self) -> f64 {
        match self {
            Exposure::Hour { stake, .. } | Exposure::Slip { stake } => stake,
        }
    }

    pub fn rounds(self) -> u32 {
        match self {
            Exposure::Hour { rounds, .. } => rounds,
            Exposure::Slip { .. } => 1,
        }
    }

    pub fn unit(self) -> &'static str {
        match self {
            Exposure::Hour { .. } => "hour",
            Exposure::Slip { .. } => "slip",
        }
    }
}

/// Table arithmetic, parlay's price with payout, where it comes from
#[derive(Clone, Copy, Debug)]
pub enum Lines {
    FromTable,
    Priced { fair: f64 },
    Stated { fair: f64, house: f64 },
}

pub struct Entry {
    pub label: &'static str,
    pub game: Game,
    pub exposure: Exposure,
    pub lines: Lines,
    pub seed: u64,
    pub provisional: &'static [&'static str],
}

pub struct Run {
    pub game: Game,
    pub staking: Staking,
    pub trials: u32,
    pub rounds: u32,
    pub bankroll: f64,
    pub base: f64,
    pub table_max: f64,
    pub checkpoints: u32,
    pub seed: u64,
    pub rounds_per_hour: f64,
    pub provisional: &'static [&'static str],
}

pub struct Chapter {
    pub name: &'static str,
    pub entries: Vec<Entry>,
    pub run: Run,
}

/// Close on double zero straight up. Page runs the martingale on an
/// even money bet at its locked default values
fn roulette() -> Chapter {
    Chapter {
        name: "roulette",
        entries: vec![Entry {
            label: "Double zero, straight up",
            game: Game::RouletteStraightUp { zeros: 2 },
            exposure: Exposure::Hour {
                stake: 10.0,
                rounds: 38,
            },
            lines: Lines::FromTable,
            seed: 0x5EED_0001_0000_0001,
            provisional: &["exposure.rounds"],
        }],
        run: Run {
            game: Game::RouletteEvenMoney { zeros: 2 },
            staking: Staking::Martingale,
            trials: 2_000,
            rounds: 500,
            bankroll: 500.0,
            base: 10.0,
            table_max: 1_000.0,
            checkpoints: 100,
            seed: 0x1234_5678_90AB_CDEF,
            rounds_per_hour: 38.0,
            provisional: &["trials", "rounds_per_hour"],
        },
    }
}

pub fn chapters() -> Vec<Chapter> {
    vec![roulette()]
}

pub fn named(name: &str) -> Result<Chapter, String> {
    chapters()
        .into_iter()
        .find(|chapter| chapter.name == name)
        .ok_or_else(|| format!("no chapter {name:?}"))
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::collections::HashSet;

    #[test]
    fn shuffle_seeds_never_meet_play_seeds() {
        let seed = 0x1234_5678_90AB_CDEF;
        let play: HashSet<u64> = (0..10_000u64)
            .map(|t| seed ^ t.wrapping_mul(GOLDEN))
            .collect();
        assert!((0..10_000u64).all(|t| !play.contains(&shuffle_seed(seed, t))));
    }
}
