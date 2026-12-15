import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { SUPABASE_URL, SUPABASE_ANON_KEY } from "./config.js";

const sb = createClient(SUPABASE_URL, SUPABASE_ANON_KEY);
const $ = (id) => document.getElementById(id);

let currentWorkout = null;

const esc = (s) =>
  String(s ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[c]);

const today = () => new Date().toISOString().slice(0, 10);

function alertError(error) {
  alert(error.message);
}

// ---------- Auth ----------
const creds = () => ({ email: $("email").value.trim(), password: $("password").value });

$("signin-btn").onclick = async () => {
  const { error } = await sb.auth.signInWithPassword(creds());
  if (error) alertError(error);
};

$("signup-btn").onclick = async () => {
  const { data, error } = await sb.auth.signUp(creds());
  if (error) return alertError(error);
  if (!data.session) alert("تحقق من بريدك الإلكتروني لتأكيد الحساب ثم سجّل الدخول.");
};

$("signout-btn").onclick = () => sb.auth.signOut();

sb.auth.onAuthStateChange((_event, session) => {
  const loggedIn = !!session;
  $("auth-section").hidden = loggedIn;
  $("app-section").hidden = !loggedIn;
  $("signout-btn").hidden = !loggedIn;
  if (loggedIn) {
    $("date").value = today();
    loadExercises();
    loadHistory();
  } else {
    currentWorkout = null;
    $("workout-view").hidden = true;
  }
});

// ---------- Exercises ----------
async function loadExercises() {
  const { data, error } = await sb.from("exercises").select("id,name").order("name");
  if (error) return alertError(error);
  $("exercise-select").innerHTML = data.map((x) => `<option value="${x.id}">${esc(x.name)}</option>`).join("");
}

$("add-exercise-btn").onclick = async () => {
  const name = $("new-exercise").value.trim();
  if (!name) return;
  const { error } = await sb.from("exercises").insert({ name });
  if (error) return alertError(error);
  $("new-exercise").value = "";
  loadExercises();
};

// ---------- Workouts ----------
$("workout-form").onsubmit = async (e) => {
  e.preventDefault();
  const { data, error } = await sb
    .from("workouts")
    .insert({ date: $("date").value, title: $("title").value.trim() || null })
    .select()
    .single();
  if (error) return alertError(error);
  $("title").value = "";
  openWorkout(data);
  loadHistory();
};

async function openWorkout(workout) {
  currentWorkout = workout;
  $("workout-view").hidden = false;
  $("workout-title").textContent = `${workout.title || "تمرين"} — ${workout.date}`;
  await renderSets();
}

async function renderSets() {
  const { data, error } = await sb
    .from("sets")
    .select("id,exercise_id,set_number,reps,weight,created_at,exercises(name)")
    .eq("workout_id", currentWorkout.id)
    .order("created_at");
  if (error) return alertError(error);

  // Group sets by exercise, keeping the order in which exercises were first added
  const groups = new Map();
  for (const s of data) {
    if (!groups.has(s.exercise_id)) groups.set(s.exercise_id, { name: s.exercises?.name, sets: [] });
    groups.get(s.exercise_id).sets.push(s);
  }

  $("sets-list").innerHTML =
    [...groups.values()]
      .map(
        (g) => `
        <div class="card" style="margin-bottom:8px">
          <h3>${esc(g.name)}</h3>
          <table>
            <tr><th>#</th><th>تكرار</th><th>وزن (kg)</th><th></th></tr>
            ${g.sets
              .map(
                (s) => `<tr>
                  <td>${s.set_number}</td>
                  <td>${s.reps}</td>
                  <td>${s.weight ?? "-"}</td>
                  <td><button class="danger" data-del="${s.id}">حذف</button></td>
                </tr>`
              )
              .join("")}
          </table>
        </div>`
      )
      .join("") || '<p class="muted">لا توجد مجموعات بعد. أضف أول مجموعة من الأعلى.</p>';
}

// Add a set: set_number = next number for this exercise inside this workout
$("set-form").onsubmit = async (e) => {
  e.preventDefault();
  if (!currentWorkout) return;
  const exerciseId = $("exercise-select").value;
  if (!exerciseId) return alert("أضف تمريناً أولاً من قسم التمارين.");

  const { count, error: countError } = await sb
    .from("sets")
    .select("id", { count: "exact", head: true })
    .eq("workout_id", currentWorkout.id)
    .eq("exercise_id", exerciseId);
  if (countError) return alertError(countError);

  const weightValue = $("weight").value;
  const { error } = await sb.from("sets").insert({
    workout_id: currentWorkout.id,
    exercise_id: exerciseId,
    set_number: (count ?? 0) + 1,
    reps: Number($("reps").value),
    weight: weightValue === "" ? null : Number(weightValue),
  });
  if (error) return alertError(error);

  $("reps").value = "";
  $("weight").value = "";
  renderSets();
};

// Delete a set (event delegation)
$("sets-list").onclick = async (e) => {
  const id = e.target.dataset.del;
  if (!id) return;
  if (!confirm("حذف هذه المجموعة؟")) return;
  const { error } = await sb.from("sets").delete().eq("id", id);
  if (error) return alertError(error);
  renderSets();
};

// ---------- History ----------
async function loadHistory() {
  const { data, error } = await sb
    .from("workouts")
    .select("id,date,title")
    .order("date", { ascending: false })
    .order("created_at", { ascending: false })
    .limit(50);
  if (error) return alertError(error);

  $("history-empty").hidden = data.length > 0;
  $("history").innerHTML = data
    .map((w) => `<li><button data-id="${w.id}">${esc(w.date)} — ${esc(w.title || "تمرين")}</button></li>`)
    .join("");
}

$("history").onclick = async (e) => {
  const id = e.target.dataset.id;
  if (!id) return;
  const { data, error } = await sb.from("workouts").select("*").eq("id", id).single();
  if (error) return alertError(error);
  openWorkout(data);
};
