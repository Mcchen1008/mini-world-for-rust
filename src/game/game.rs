//! `ClientGame` and its stages: `SimpleLoadingStage`, `MainMenuStage`,
//! `SurviveGame`. The active stage is what `ClientMgr:gotoGame(name)` selects
//! (`ClientCurGame` in Lua).

use std::collections::HashMap;

use crate::game::event::EventValue;

/// A `PlayerBriefInfo` row of a multiplayer game.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct PlayerBriefInfo {
    pub uin: i64,
    pub nick: String,
    pub team: i32,
    pub score: i32,
    pub result: i32,
    pub is_host: bool,
    pub alive: bool,
}

/// Which stage implementation is active.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub enum Stage {
    #[default]
    None,
    SimpleLoading,
    MainMenu,
    Survive,
}

impl Stage {
    pub fn from_name(name: &str) -> Stage {
        match name {
            "SimpleLoadingStage" => Stage::SimpleLoading,
            "MainMenuStage" => Stage::MainMenu,
            "SurviveGame" | "MpGameSurvive" | "StandaloneServer" => Stage::Survive,
            _ => Stage::None,
        }
    }
    pub fn type_name(&self) -> &'static str {
        match self {
            Stage::None => "none",
            Stage::SimpleLoading => "SimpleLoadingStage",
            Stage::MainMenu => "MainMenuStage",
            Stage::Survive => "SurviveGame",
        }
    }
    /// `ClientGame:isInGame()` — inside a playable world. The lobby
    /// (`MainMenuStage`) is not: its scripts take the `not isInGame()`
    /// branches there (closing the friend page re-shows the lobby through
    /// `FriendFrame_OnHide`, lobby buttons run their offline paths, and the
    /// in-game mouse hand-off `setOperateUI` only applies in a world).
    pub fn is_in_game(&self) -> bool {
        matches!(self, Stage::Survive)
    }
}

/// `ClientGame` base state shared by every stage.
#[derive(Clone, Debug)]
pub struct ClientGame {
    pub stage: Stage,
    pub in_game: bool,
    pub in_setting: bool,
    pub in_modify_key: bool,
    pub name: String,
    pub host_uin: i64,
    pub players: Vec<PlayerBriefInfo>,
    pub team_scores: HashMap<i32, i32>,
    pub team_results: HashMap<i32, i32>,
    /// `SurviveGameConfig` / rule overrides (gamerule id → option id).
    pub rules: HashMap<i32, i32>,
    pub judge_uin: i64,
    pub max_player_num: i32,
    pub num_team: i32,
    pub operable: bool,
    pub minimap_enabled: bool,
    pub start_time: f64,
}

impl Default for ClientGame {
    fn default() -> Self {
        ClientGame {
            stage: Stage::None,
            in_game: false,
            in_setting: false,
            in_modify_key: false,
            name: "none".into(),
            host_uin: 0,
            players: Vec::new(),
            team_scores: HashMap::new(),
            team_results: HashMap::new(),
            rules: HashMap::new(),
            judge_uin: 0,
            max_player_num: 41, // MAX_PLAYER_NUM
            num_team: 0,
            operable: true,
            minimap_enabled: true,
            start_time: 0.0,
        }
    }
}

impl ClientGame {
    pub fn new() -> ClientGame {
        ClientGame::default()
    }
    /// `gotoGame` — switch the stage; returns true if the name was known.
    pub fn goto_stage(&mut self, name: &str, now: f64) -> bool {
        self.stage = Stage::from_name(name);
        self.name = name.to_string();
        self.in_game = self.stage.is_in_game();
        self.start_time = now;
        self.stage != Stage::None
    }
    pub fn leave(&mut self) {
        self.stage = Stage::None;
        self.in_game = false;
        self.players.clear();
        self.team_scores.clear();
        self.rules.clear();
        self.num_team = 0;
    }
    pub fn type_name(&self) -> &'static str {
        self.stage.type_name()
    }
    pub fn num_players(&self) -> i32 {
        self.players.len() as i32
    }
    pub fn num_team(&self) -> i32 {
        self.num_team
    }
    pub fn max_player_num(&self) -> i32 {
        self.max_player_num
    }
    pub fn add_player(&mut self, info: PlayerBriefInfo) {
        if info.is_host {
            self.host_uin = info.uin;
        }
        match self.players.iter_mut().find(|p| p.uin == info.uin) {
            Some(p) => *p = info,
            None => self.players.push(info),
        }
    }
    pub fn remove_player(&mut self, uin: i64) -> bool {
        let n = self.players.len();
        self.players.retain(|p| p.uin != uin);
        n != self.players.len()
    }
    pub fn player(&self, uin: i64) -> Option<&PlayerBriefInfo> {
        self.players.iter().find(|p| p.uin == uin)
    }
    pub fn ith_player(&self, i: i32) -> Option<&PlayerBriefInfo> {
        self.players.get(usize::try_from(i).ok()?).or_else(|| self.players.iter().filter(|p| p.uin == i as i64).next())
    }
    pub fn is_host(&self, uin: i64) -> bool {
        self.host_uin == uin && uin != 0
    }
    pub fn team_score(&self, team: i32) -> i32 {
        self.team_scores.get(&team).copied().unwrap_or(0)
    }
    pub fn rule_value(&self, rule: i32) -> i32 {
        self.rules.get(&rule).copied().unwrap_or(0)
    }
    pub fn set_rule_value(&mut self, rule: i32, option: i32) {
        self.rules.insert(rule, option);
    }
    pub fn reset_rules(&mut self) {
        self.rules.clear();
        self.team_scores.clear();
        self.team_results.clear();
    }
    pub fn player_values(&self) -> Vec<EventValue> {
        self.players.iter().map(|p| EventValue::Str(format!("{},{},{},{}", p.uin, p.nick, p.team, p.score))).collect()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn stages() {
        assert_eq!(Stage::from_name("MainMenuStage"), Stage::MainMenu);
        assert_eq!(Stage::from_name("SurviveGame"), Stage::Survive);
        assert_eq!(Stage::from_name("SimpleLoadingStage"), Stage::SimpleLoading);
        assert_eq!(Stage::from_name("bogus"), Stage::None);
        assert!(Stage::Survive.is_in_game());
        assert!(!Stage::SimpleLoading.is_in_game());
        assert!(!Stage::MainMenu.is_in_game());
        assert_eq!(Stage::Survive.type_name(), "SurviveGame");
    }

    #[test]
    fn game_roster_and_rules() {
        let mut g = ClientGame::new();
        assert!(g.goto_stage("MainMenuStage", 1.0));
        assert!(!g.in_game, "the lobby is not an in-game stage");
        assert_eq!(g.type_name(), "MainMenuStage");
        assert!(!g.goto_stage("nope", 2.0));
        assert!(!g.in_game);
        g.add_player(PlayerBriefInfo { uin: 7, nick: "a".into(), is_host: true, team: 1, score: 3, ..Default::default() });
        g.add_player(PlayerBriefInfo { uin: 8, nick: "b".into(), team: 2, ..Default::default() });
        g.add_player(PlayerBriefInfo { uin: 7, nick: "a2".into(), is_host: true, team: 1, ..Default::default() });
        assert_eq!(g.num_players(), 2);
        assert_eq!(g.player(7).unwrap().nick, "a2");
        assert!(g.is_host(7) && !g.is_host(8));
        assert_eq!(g.ith_player(1).unwrap().uin, 8);
        g.team_scores.insert(1, 5);
        assert_eq!(g.team_score(1), 5);
        g.set_rule_value(1, 2);
        assert_eq!(g.rule_value(1), 2);
        assert_eq!(g.max_player_num(), 41);
        assert!(g.remove_player(8) && !g.remove_player(8));
        assert_eq!(g.player_values().len(), 1);
        g.leave();
        assert_eq!(g.stage, Stage::None);
        assert!(g.players.is_empty() && g.rules.is_empty());
    }
}
