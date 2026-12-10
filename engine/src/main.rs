//! Sweep harness
//! - `ledger` prints a chapter's lines
//! - `figures` writes the five figure files used for boot
//! - `stability` finds where a pages run bands settle

mod harness;

use harness::chapters::{self, Entry};
use harness::ledger;
use std::process::ExitCode;

const USAGE: &str = "usage:
  line-three-engine ledger <chapter>";

#[derive(Debug, PartialEq)]
enum Command {
    Ledger { chapter: String },
}

fn parse_args(args: &[String]) -> Resut<Command, String> {
    match args {
        [command, chapter] if command == "ledger" => Ok(Command::Ledger {
            chapter: chapter.clone(),
        }),
        _ => Err(USAGE.to_string()),
    }
}

fn print_entry(entry: &Entry) {
    let payouts = ledger::payouts(entry);
    println!(
        "{}: fair {:.2} to 1, house {:.2} to 1",
        entry.label, payouts.fair, payouts.house
    )
}

fn run(command: Command) -> Result<(), String> {
    match command {
        Command::Ledger { chapter } => {
            chapters::named(&chapter)?
                .entries
                .iter()
                .for_each(print_entry);
            Ok(())
        }
    }
}

fn main() -> ExitCode {
    let args: Vec<String> = std::env::args().skip(1).collect();
    match parse_args(&args).and_then(run) {
        Ok(()) => ExitCode::SUCCESS,
        Err(message) => {
            eprintln!("{message}");
            ExitCode::from(2)
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn args(words: &[&str]) -> Vec<String> {
        words.iter().map(|w| w.to_string()).collect()
    }

    #[test]
    fn parse_args_reads_each_command() {
        assert_eq!(
            parse_args(&args(&["ledger", "roulette"])),
            Ok(Command::Ledger {
                chapter: "roulette".into()
            })
        );
    }

    #[test]
    fn parse_args_refuses_what_it_cannot_run() {
        assert_eq!(parse_args(&args(&["sweep"])), Err(USAGE.to_string()));
    }
}
