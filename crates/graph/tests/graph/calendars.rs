use hyperbox_conformance::gmail::FakeToken;
use hyperbox_conformance::graph::{FakeCalendar, FakeGraph, TOKEN, series, single};
use hyperbox_core::contract;
use hyperbox_core::contract::calendar::{CalendarRange, CalendarSource, Coverage};
use hyperbox_graph::{Blocked, Error, MeetingProvider};

use crate::{MAIN, SHARED, client, client_with};

#[tokio::test]
async fn every_page_of_calendars_with_server_colors_and_rights() {
    let fake = FakeGraph::start().await;
    {
        let mut state = fake.state();
        state.calendar_page = 1;
        state
            .calendars
            .push(FakeCalendar::new("cal-third", "Birthdays"));
    }
    let calendars = client(&fake).calendars().await.unwrap();

    let ids: Vec<_> = calendars.iter().map(|c| c.id.as_str()).collect();
    assert_eq!(ids, [MAIN, SHARED, "cal-third"]);
    let main = &calendars[0];
    assert_eq!(main.color.as_deref(), Some("#3a87ad"));
    assert!(main.can_edit && main.is_default);
    assert_eq!(main.meeting_providers, [MeetingProvider::TeamsForBusiness]);
    assert_eq!(main.owner.as_ref().unwrap().address, "lina@example.com");
    let shared = &calendars[1];
    assert_eq!(shared.color, None, "an empty hexColor is no color");
    assert!(!shared.can_edit && !shared.is_default);
    assert!(shared.meeting_providers.is_empty());
}

/// Calendars of other groups, such as a family calendar, are not in `/me/calendars`.
#[tokio::test]
async fn calendars_of_every_group_each_once() {
    let fake = FakeGraph::start().await;
    {
        let mut state = fake.state();
        state.calendar_page = 1;
        for id in ["cal-family", "cal-friends"] {
            let mut other = FakeCalendar::new(id, "Family");
            other.group = "group-others".into();
            state.calendars.push(other);
        }
    }

    let calendars = client(&fake).calendars().await.unwrap();

    let ids: Vec<_> = calendars.iter().map(|c| c.id.as_str()).collect();
    assert_eq!(ids, [MAIN, SHARED, "cal-family", "cal-friends"]);
}

#[tokio::test]
async fn a_mailbox_without_calendar_groups_keeps_its_default_list() {
    for status in [400, 404] {
        let fake = FakeGraph::start().await;
        fake.state().groups_refused = Some(status);

        let calendars = client(&fake).calendars().await.unwrap();

        assert_eq!(calendars.len(), 2, "{status}");
    }
}

/// A list with a part missing would delete the stored calendars of that part.
#[tokio::test]
async fn a_failed_list_of_groups_fails_the_whole_list() {
    let fake = FakeGraph::start().await;
    fake.state().groups_refused = Some(500);

    let err = client(&fake).calendars().await.unwrap_err();

    assert!(matches!(err, Error::Server { .. }), "{err:?}");
}

#[tokio::test]
async fn a_tenant_without_consent_is_blocked() {
    let fake = FakeGraph::start().await;
    fake.state().consent_missing = true;

    let err = client(&fake).calendars().await.unwrap_err();

    assert_eq!(
        err,
        Error::Blocked {
            reason: Blocked::AdminConsent,
            help: None,
        }
    );
}

#[tokio::test]
async fn a_refused_token_is_refreshed_once() {
    let fake = FakeGraph::start().await;
    let token = FakeToken::rotating(&["stale-token", TOKEN]);

    let calendars = client_with(&fake, token.clone()).calendars().await.unwrap();

    assert_eq!(calendars.len(), 2);
    assert_eq!(token.invalidated(), ["stale-token"]);
}

#[tokio::test]
async fn a_token_refused_twice_is_auth_without_the_token_in_the_text() {
    let fake = FakeGraph::start().await;
    let token = FakeToken::new("stale-token");

    let err = client_with(&fake, token).calendars().await.unwrap_err();

    let Error::Auth(text) = &err else {
        panic!("{err:?}");
    };
    assert!(!text.contains("stale-token"), "{text}");
}

fn year() -> CalendarRange {
    CalendarRange {
        start_ms: 1_790_000_000_000,
        end_ms: 1_800_000_000_000,
        start_date: String::new(),
        end_date: String::new(),
    }
}

/// The app's own list: the primary first, then every other one, which is only shown.
#[tokio::test]
async fn the_source_lists_the_other_calendars_as_read_only() {
    let fake = FakeGraph::start().await;
    let mut family = FakeCalendar::new("cal-family", "Family");
    family.group = "group-others".into();
    fake.state().calendars.push(family);

    let listed = CalendarSource::calendars(&client(&fake)).await.unwrap();

    let seen: Vec<_> = listed
        .iter()
        .map(|c| (c.remote_id.as_str(), c.primary, c.writable))
        .collect();
    assert_eq!(
        seen,
        [
            (MAIN, true, true),
            (SHARED, false, false),
            ("cal-family", false, false)
        ]
    );
}

/// Each calendar gives its own events, at first and in later changes.
#[tokio::test]
async fn the_source_reads_each_calendar_by_itself() {
    let fake = FakeGraph::start().await;
    let mut family = FakeCalendar::new("cal-family", "Family");
    family.group = "group-others".into();
    fake.state().calendars.push(family);
    fake.put(
        MAIN,
        single(
            "e-main",
            "Budget",
            "2026-11-18T09:00:00",
            "2026-11-18T10:00:00",
        ),
    );
    fake.put(
        "cal-family",
        single(
            "e-family",
            "Swimming",
            "2026-11-19T09:00:00",
            "2026-11-19T10:00:00",
        ),
    );
    let graph = client(&fake);

    let mut cursors = Vec::new();
    for (calendar, title) in [(MAIN, "Budget"), ("cal-family", "Swimming")] {
        let page = CalendarSource::changes(&graph, calendar, &year(), None)
            .await
            .unwrap();
        let titles: Vec<_> = page.items.iter().map(|i| i.event.title.as_str()).collect();
        assert_eq!(titles, [title], "{calendar}");
        assert_eq!(page.coverage, Coverage::Window);
        cursors.push((calendar, page.cursor));
    }
    fake.put(
        "cal-family",
        single(
            "e-new",
            "Dentist",
            "2026-11-20T09:00:00",
            "2026-11-20T10:00:00",
        ),
    );
    let mut found = Vec::new();
    for (calendar, cursor) in &cursors {
        let page = CalendarSource::changes(&graph, calendar, &year(), Some(cursor))
            .await
            .unwrap();
        assert_eq!(page.coverage, Coverage::Delta, "{calendar}");
        found.extend(page.items.into_iter().map(|i| (*calendar, i.event.title)));
    }
    assert_eq!(found, [("cal-family", "Dentist".to_owned())]);
}

#[tokio::test]
async fn the_source_changes_only_the_primary_calendar() {
    let fake = FakeGraph::start().await;
    fake.state()
        .calendars
        .push(FakeCalendar::new("cal-family", "Family"));

    let err = CalendarSource::delete(&client(&fake), "cal-family", "e1", "r1")
        .await
        .unwrap_err();

    assert!(matches!(err, contract::Error::Rejected(_)), "{err:?}");
    assert!(!fake.state().seen.iter().any(|s| s.method == "DELETE"));
}

/// A page that names a series only by its master still reads the series.
#[tokio::test]
async fn a_listed_master_reads_its_series() {
    let fake = FakeGraph::start().await;
    let weekly = series(
        "s1",
        "Choir",
        &[("2026-11-20T09:00:00", "2026-11-20T10:00:00")],
    );
    fake.state().masters_listed = true;
    fake.put(MAIN, weekly[0].clone());

    let page = CalendarSource::changes(&client(&fake), MAIN, &year(), None)
        .await
        .unwrap();

    assert_eq!(page.skipped, 0);
    let titles: Vec<_> = page.items.iter().map(|i| i.event.title.as_str()).collect();
    assert_eq!(titles, ["Choir"]);
}
