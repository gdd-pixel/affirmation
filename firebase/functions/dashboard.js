// Tableau de bord Phil'O : totaux calculés à partir du champ `stats` des
// documents `users` (écrit par l'app, lib/backend/user_stats.dart).
//
// - `buildDashboard` : chaque nuit, enregistre les totaux dans
//   `dashboard/latest` et `dashboard/{AAAA-MM-JJ}` (archive).
// - `getDashboard` : appelée par la page web (firebase/public/index.html),
//   renvoie `dashboard/latest`, ou recalcule tout avec `{refresh: true}`.
//
// La collection `dashboard` n'a pas de règle Firestore : personne ne peut la
// lire depuis l'app, seules ces fonctions y accèdent.

const functions = require("firebase-functions");
const admin = require("firebase-admin");

// Comptes Google autorisés à voir le tableau de bord.
const kDashboardAdmins = ["angelwood439@gmail.com"];

const kDay = 24 * 60 * 60 * 1000;

const kContentKeys = [
  "affirmationsRead",
  "likes",
  "favoritesRead",
  "journalTotal",
  "intentions",
  "lessonsRead",
  "breathingStarted",
  "breathingCompleted",
  "categoryChanges",
  "themeChanges",
];

const kPlatforms = ["all", "ios", "android"];
const kPeriods = { "7": 7, "30": 30, all: null };

function toDate(value) {
  if (!value) {
    return null;
  }
  if (typeof value.toDate === "function") {
    return value.toDate();
  }
  const date = new Date(value);
  return isNaN(date) ? null : date;
}

function count(value) {
  return typeof value === "number" ? value : 0;
}

/** Compteurs d'un objet imbriqué : [["a.b", 3], …]. */
function numericLeaves(object, prefix = "") {
  const leaves = [];
  for (const [key, value] of Object.entries(object || {})) {
    const path = prefix ? `${prefix}.${key}` : key;
    if (typeof value === "number") {
      leaves.push([path, value]);
    } else if (value && typeof value === "object" && !Array.isArray(value) &&
        typeof value.toDate !== "function") {
      leaves.push(...numericLeaves(value, path));
    }
  }
  return leaves;
}

// Début du parcours : première ouverture, ou première étape de
// l'onboarding, ou création du compte.
function startDate(stats, createdTime) {
  const dates = [toDate(stats.sessions && stats.sessions.firstOpenAt)];
  const steps = (stats.onboarding && stats.onboarding.steps) || {};
  for (const value of Object.values(steps)) {
    dates.push(toDate(value));
  }
  dates.push(toDate(createdTime));
  const valid = dates.filter(Boolean).map((d) => d.getTime());
  return valid.length ? new Date(Math.min(...valid)) : null;
}

function dayKey(date) {
  return date.toISOString().slice(0, 10);
}

// Lundi de la semaine de [date], `AAAA-MM-JJ`.
function weekKey(date) {
  const day = new Date(
    Date.UTC(date.getUTCFullYear(), date.getUTCMonth(), date.getUTCDate())
  );
  day.setUTCDate(day.getUTCDate() - ((day.getUTCDay() + 6) % 7));
  return dayKey(day);
}

function pct(part, total) {
  return total ? Math.round((1000 * part) / total) / 10 : null;
}

// Totaux d'un groupe d'utilisateurs.
function summarize(users, now) {
  const result = {
    users: users.length,
    onboarding: {
      steps: {},
      completed: 0,
      stoppedAt: {},
      intro: { completed: 0, skipped: 0, skippedAt: {} },
      // Réponses aux questions (lib/backend/user_stats.dart,
      // `onboardingAnswer`) : nombre d'utilisateurs par réponse.
      answers: { age: {}, afterBreathing: {} },
    },
    paywall: {
      viewed: 0,
      // Écran des abonnements et offre réduite (onboarding_paywall.dart).
      plansViewed: 0,
      offerViewed: 0,
      lastChanceViewed: 0,
      lastChanceAccepted: 0,
      ctaTapped: 0,
      trialStarted: 0,
      cancelledOrFailed: 0,
      offerUnavailable: 0,
      restoreTapped: 0,
      restored: 0,
      reminderOn: 0,
      // Formule achetée : nombre d'utilisateurs par paquet RevenueCat.
      packages: {},
      // Chaque compteur de stats.paywall (ex. « offerCardTaps.top »,
      // « purchase.done.annual ») : nombre d'utilisateurs qui l'ont fait au
      // moins une fois, et nombre total de fois.
      events: {},
      eventTotals: {},
      // Écran d'où vient l'achat (plans, cardTop, cardBottom, lastChance).
      sources: {},
    },
    retention: {
      day1: { eligible: 0, returned: 0 },
      week1: { eligible: 0, returned: 0 },
      firstWeekOpens: 0,
      firstWeekDays: [0, 0, 0, 0, 0, 0, 0],
    },
    missions: {
      users: 0,
      completed: 0,
      day1: {},
      byMission: {},
      goalReachedUsers: 0,
      firstWeekGoalDays: 0,
    },
    content: {},
    widget: { tutorialViewed: 0, pinTapped: 0, installed: 0 },
    // « Est-ce que tu aimes Phil'O ? » (lib/components/feedback_prompt.dart).
    feedback: { asked: 0, yes: 0, no: 0, laterOnly: 0, comments: [] },
  };
  for (const key of kContentKeys) {
    result.content[key] = { users: 0, total: 0 };
  }

  for (const { stats, start } of users) {
    const onboarding = stats.onboarding || {};
    const o = result.onboarding;
    for (const key of Object.keys(onboarding.steps || {})) {
      o.steps[key] = (o.steps[key] || 0) + 1;
    }
    if (onboarding.completedAt) {
      o.completed++;
    } else if (onboarding.lastStep) {
      o.stoppedAt[onboarding.lastStep] =
        (o.stoppedAt[onboarding.lastStep] || 0) + 1;
    }
    const answers = onboarding.answers || {};
    for (const question of Object.keys(o.answers)) {
      const answer = answers[question];
      if (typeof answer === "string" && answer) {
        o.answers[question][answer] = (o.answers[question][answer] || 0) + 1;
      }
    }
    if (onboarding.introStory === "completed") {
      o.intro.completed++;
    } else if (onboarding.introStory === "skipped") {
      o.intro.skipped++;
      const scene = onboarding.introStorySkippedAt || "?";
      o.intro.skippedAt[scene] = (o.intro.skippedAt[scene] || 0) + 1;
    }

    const paywall = stats.paywall || {};
    const p = result.paywall;
    if (count(paywall.views) > 0) p.viewed++;
    if (count(paywall.plansViews) > 0) p.plansViewed++;
    if (count(paywall.offerViews) > 0) p.offerViewed++;
    if (count(paywall.lastChanceViews) > 0) p.lastChanceViewed++;
    if (count(paywall.lastChanceAccepted) > 0) p.lastChanceAccepted++;
    if (count(paywall.ctaTaps) > 0) p.ctaTapped++;
    if (typeof paywall.package === "string" && paywall.package) {
      p.packages[paywall.package] = (p.packages[paywall.package] || 0) + 1;
    }
    if (paywall.trialStartedAt) p.trialStarted++;
    if (count(paywall.purchaseCancelledOrFailed) > 0) p.cancelledOrFailed++;
    if (count(paywall.offerUnavailable) > 0) p.offerUnavailable++;
    if (count(paywall.restoreTaps) > 0) p.restoreTapped++;
    if (paywall.restored === true) p.restored++;
    if (paywall.reminderOn === true) p.reminderOn++;
    for (const [path, value] of numericLeaves(paywall)) {
      if (value > 0) {
        p.events[path] = (p.events[path] || 0) + 1;
        p.eventTotals[path] = (p.eventTotals[path] || 0) + value;
      }
    }
    if (typeof paywall.purchaseSource === "string" && paywall.purchaseSource) {
      p.sources[paywall.purchaseSource] =
        (p.sources[paywall.purchaseSource] || 0) + 1;
    }

    // Rétention : seulement les utilisateurs dont le jour 1 (ou la
    // semaine 1) est terminé.
    const sessions = stats.sessions || {};
    const r = result.retention;
    const age = start ? (now - start) / kDay : 0;
    if (age >= 2) {
      r.day1.eligible++;
      if (sessions.returnedDay1 === true) r.day1.returned++;
    }
    if (age >= 8) {
      r.week1.eligible++;
      if (sessions.returnedWeek1 === true) r.week1.returned++;
      const days = (sessions.firstWeekDays || []).length;
      if (days >= 1) r.firstWeekDays[Math.min(days, 7) - 1]++;
      r.firstWeekOpens += count(sessions.firstWeekOpens);
    }

    const missions = stats.missions || {};
    const m = result.missions;
    if (count(missions.completed) > 0) m.users++;
    m.completed += count(missions.completed);
    for (const name of Object.keys(missions.day1 || {})) {
      m.day1[name] = (m.day1[name] || 0) + 1;
    }
    for (const [name, value] of Object.entries(missions.byMission || {})) {
      m.byMission[name] = (m.byMission[name] || 0) + count(value);
    }
    if (count(missions.goalReachedDays) > 0) m.goalReachedUsers++;
    m.firstWeekGoalDays += count(missions.firstWeekGoalDays);

    const content = stats.content || {};
    for (const key of kContentKeys) {
      const value = count(content[key]);
      if (value > 0) {
        result.content[key].users++;
        result.content[key].total += value;
      }
    }

    const widget = stats.widget || {};
    const w = result.widget;
    if (count(widget.tutorialViews) > 0) w.tutorialViewed++;
    if (count(widget.pinTaps) > 0) w.pinTapped++;
    if (widget.installed === true || widget.installedAt) w.installed++;

    const feedback = stats.feedback || {};
    const f = result.feedback;
    if (count(feedback.asks) > 0) {
      f.asked++;
      if (feedback.answer === "yes") f.yes++;
      else if (feedback.answer === "no") f.no++;
      else f.laterOnly++;
    }
    for (const comment of feedback.comments || []) {
      const at = toDate(comment && comment.at);
      if (comment && comment.text) {
        f.comments.push({
          text: String(comment.text).slice(0, 1000),
          at: at ? at.toISOString() : null,
          platform: (stats.device && stats.device.platform) || "other",
        });
      }
    }
  }
  // Les 50 avis les plus récents.
  result.feedback.comments = result.feedback.comments
    .sort((a, b) => String(b.at).localeCompare(String(a.at)))
    .slice(0, 50);
  return result;
}

// Cohortes par semaine de début (toutes plateformes), 8 dernières semaines.
function cohorts(users, now) {
  const weeks = {};
  for (const user of users) {
    if (!user.start || now - user.start > 8 * 7 * kDay) {
      continue;
    }
    const key = weekKey(user.start);
    (weeks[key] = weeks[key] || []).push(user);
  }
  return Object.keys(weeks)
    .sort()
    .reverse()
    .map((week) => {
      const s = summarize(weeks[week], now);
      return {
        week,
        users: s.users,
        onboardingCompleted: pct(s.onboarding.completed, s.users),
        trialStarted: pct(s.paywall.trialStarted, s.users),
        day1: pct(s.retention.day1.returned, s.retention.day1.eligible),
        week1: pct(s.retention.week1.returned, s.retention.week1.eligible),
        widgetInstalled: pct(s.widget.installed, s.users),
      };
    });
}

// [docs] : `{stats, created_time}` de chaque utilisateur.
function aggregate(docs, now = new Date()) {
  const users = [];
  let testers = 0;
  for (const doc of docs) {
    const stats = doc.stats;
    if (!stats || typeof stats !== "object") {
      continue;
    }
    // Comptes de test (cadenas du paywall) : jamais comptés.
    if (stats.paywall && stats.paywall.testerUnlock === true) {
      testers++;
      continue;
    }
    users.push({
      stats,
      start: startDate(stats, doc.created_time),
      platform: (stats.device && stats.device.platform) || "other",
    });
  }

  const segments = {};
  for (const platform of kPlatforms) {
    for (const [period, days] of Object.entries(kPeriods)) {
      const group = users.filter(
        (u) =>
          (platform === "all" || u.platform === platform) &&
          (days === null || (u.start && now - u.start <= days * kDay))
      );
      segments[`${platform}_${period}`] = summarize(group, now);
    }
  }
  return {
    generatedAt: now.toISOString(),
    testersExcluded: testers,
    segments,
    cohorts: cohorts(users, now),
  };
}

async function buildDashboard() {
  const firestore = admin.firestore();
  const snapshot = await firestore
    .collection("users")
    .select("stats", "created_time")
    .get();
  const data = aggregate(
    snapshot.docs.map((doc) => doc.data()),
    new Date()
  );
  const batch = firestore.batch();
  const collection = firestore.collection("dashboard");
  batch.set(collection.doc("latest"), data);
  batch.set(collection.doc(data.generatedAt.slice(0, 10)), data);
  await batch.commit();
  return data;
}

exports.buildDashboard = functions
  .runWith({ timeoutSeconds: 540, memory: "1GB" })
  .pubsub.schedule("every day 04:00")
  .timeZone("Europe/Paris")
  .onRun(async () => {
    await buildDashboard();
  });

exports.getDashboard = functions
  .runWith({ timeoutSeconds: 300, memory: "1GB" })
  .https.onCall(async (data, context) => {
    const token = (context.auth && context.auth.token) || {};
    if (!token.email_verified || !kDashboardAdmins.includes(token.email)) {
      throw new functions.https.HttpsError(
        "permission-denied",
        "Ce compte n'a pas accès au tableau de bord."
      );
    }
    if (data && data.refresh) {
      return buildDashboard();
    }
    const latest = await admin
      .firestore()
      .collection("dashboard")
      .doc("latest")
      .get();
    return latest.exists ? latest.data() : buildDashboard();
  });

exports.aggregate = aggregate;
