//! There are three ledger lines for a single entry.
//! The first two are exact arithmetic
//! The third comes from a simulation sized so dollars printed on
//! the page are correct.

use crate::harness::chapters::{Draw, Entry, Game, Lines};
use line_three_engine::generators::IidTable;

#[derive(Debug, PartialEq)]
pub struct Payouts {
    pub fair: f64,
    pub house: f64,
}

pub fn single_payout(table: &IidTable) -> Payouts {
    let mut wins = Vec::new();
    let mut p_lose = 0.0;
    let mut prev = 0.0;
    for (cum, net) in table.cum.iter().zip(&table.net) {
        let p = cum - prev;
        prev = *cum;
        if *net > 0.0 {
            wins.push((p, *net));
        } else if *net == -1.0 {
            p_lose += p;
        } else {
            assert_eq!(*net, 0.0, "net {net} is neither a win, a loss, nor a push");
        }
    }
    assert_eq!(
        wins.len(),
        1,
        "table has {} winning payouts, not one)",
        wins.len()
    );
    let (p_win, house) = wins[0];
    Payouts {
        fair: p_lose / p_win,
        house,
    }
}

pub fn payouts(entry: &Entry) -> Payouts {
    match (entry.lines, &entry.game) {
        (Lines::FromTable, game) => match game.draw() {
            Draw::Table(table) => single_payout(&table),
            Draw::Composite => panic!("{} has no tble to read lines 1 and 2 from", entry.label),
        },
        (Lines::Priced { fair }, Game::Parlay { .. }) => Payouts {
            fair,
            house: entry.game.variant(),
        },
        (Lines::Priced { .. }, _) => {
            panic!("{} is priced like a parlay and isn't one", entry.label)
        }
        (Lines::Stated { fair, house }, _) => Payouts { fair, house },
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use three_line_engine::generators::{any_seven, baccarat_banker, roulette_straight_up};

    fn close(a: f64, b: f64) -> bool {
        (a - b).abs() < 1e-9
    }

    #[test]
    fn single_payout_reads_roulette_banker_and_any_seven() {
        let wheel = single_payout(&roulette_straight_up(2));
        assert!(close(wheel.fair, 37.0) && close(wheel.house, 35.0));
        let banker = single_payout(&baccarat_banker());
        assert!(close(banker.fair, 0.44247 / 0.458597) && close(banker.house, 0.95));
        let seven = single_payout(&any_seven());
        assert!(close(seven.fair, 5.0) && close(seven.house, 4.0));
    }

    #[test]
    #[should_panic(expected "winning payouts, not one")]
    fn single_payout_refuses_two_winning_payouts() {
        single_payout(&IidTable::new(&[(0.5, -1.0), (0.25, 1.0), (0.25, 2.0)]));
    }
}
