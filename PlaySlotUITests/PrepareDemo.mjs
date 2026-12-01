import { randomBytes } from "node:crypto";
import { existsSync, readFileSync, writeFileSync } from "node:fs";

const project = "playslot-f99c3";
const projectPath = "projects/" + project + "/databases/(default)/documents";
const firestore = "https://firestore.googleapis.com/v1/" + projectPath;
const file = process.env.RUNNER_TEMP + "/playslot-screenshot-account.json";
const key = process.env.FIREBASE_CLIENT_KEY;
let state;

async function request(url, method, body, headers = {}) {
    const response = await fetch(url, {
        method, headers: { "Content-Type": "application/json", ...headers },
        body: body ? JSON.stringify(body) : undefined,
        signal: AbortSignal.timeout(20_000)
    });
    const data = await response.json();
    if (!response.ok) {
        throw Object.assign(new Error(data.error?.status || String(response.status)), { status: response.status });
    }
    return data;
}

function auth(action, data) {
    return request("https://identitytoolkit.googleapis.com/v1/accounts:" + action + "?key=" + encodeURIComponent(key),
        "POST", data, { "X-Ios-Bundle-Identifier": "com.siam.PlaySlot" });
}

function database(path, method, body) {
    return request(firestore + path, method, body, { Authorization: "Bearer " + state.token });
}

const fields = values => Object.fromEntries(Object.entries(values).map(([key, value]) =>
    [key, typeof value === "boolean" ? { booleanValue: value } : { stringValue: value }]));
const timestamp = millis => ({ timestampValue: new Date(millis).toISOString() });

function create(path, values, createdAt = false) {
    const write = { update: { name: projectPath + "/" + path, fields: values }, currentDocument: { exists: false } };
    if (createdAt) write.updateTransforms = [{ fieldPath: "createdAt", setToServerValue: "REQUEST_TIME" }];
    return write;
}

function saveState() {
    writeFileSync(file, JSON.stringify(state), { mode: 0o600 });
}

async function prepare() {
    const id = randomBytes(10).toString("hex");
    const email = "capture-" + id + "@example.test";
    const password = randomBytes(20).toString("hex") + "Aa9!";
    console.log("::add-mask::" + password);
    const account = await auth("signUp", { email, password, returnSecureToken: true });
    console.log("::add-mask::" + account.idToken);
    state = { email, password, token: account.idToken, paths: [] };
    saveState();

    const uid = account.localId;
    const groundId = "demo-football";
    let slotId;
    let start;
    const today = Math.floor((Date.now() + 21_600_000) / 86_400_000) * 86_400_000 - 21_600_000;
    for (let day = 1; day <= 7; day++) {
        start = today + day * 86_400_000 + 19 * 3_600_000;
        slotId = groundId + "_" + start;
        try {
            await database("/slots/" + slotId, "GET");
        } catch (error) {
            if (error.status === 404) break;
            throw error;
        }
        slotId = undefined;
    }
    if (!slotId) throw new Error("No unused demo slot was available");

    const bookingId = "capture-" + id;
    const profilePath = "users/" + uid;
    const slotPath = "slots/" + slotId;
    const bookingPath = "bookings/" + bookingId;
    const writes = [
        create(profilePath, fields({ id: uid, name: "PlaySlot Demo", email, role: "student" }), true),
        create(slotPath, { ...fields({ id: slotId, groundId, isBooked: true, bookingId }),
            startTime: timestamp(start), endTime: timestamp(start + 3_600_000) }),
        create(bookingPath, { ...fields({ id: bookingId, userId: uid, groundId, slotId,
            groundName: "Campus Football Field", status: "confirmed" }),
            startTime: timestamp(start), endTime: timestamp(start + 3_600_000) }, true)
    ];
    // Provide a starting point for the slot picker even when the live demo dates have passed.
    let openPath;
    for (const hour of [16, 17, 18, 19, 8, 9, 10, 11, 12, 13, 14, 15]) {
        const openStart = today + 86_400_000 + hour * 3_600_000;
        const openId = "demo-basketball_" + openStart;
        openPath = "slots/" + openId;
        try {
            const existing = await database("/" + openPath, "GET");
            if (existing.fields?.isBooked?.booleanValue === false) break;
        } catch (error) {
            if (error.status !== 404) throw error;
            writes.push(create(openPath, { ...fields({ id: openId, groundId: "demo-basketball",
                isBooked: false, bookingId: "" }), startTime: timestamp(openStart),
                endTime: timestamp(openStart + 3_600_000) }));
            break;
        }
        openPath = undefined;
    }
    if (!openPath) throw new Error("No open basketball slot is available for screenshots");

    const result = await database(":commit", "POST", { writes });
    state.paths = [bookingPath, slotPath, profilePath];
    if (writes.length === 4) state.openSlot = { path: openPath, updateTime: result.writeResults.at(-1).updateTime };
    saveState();
    writeFileSync("PlaySlotUITests/DemoLogin.json", JSON.stringify({ email, password }), { mode: 0o600 });
}

async function cleanup() {
    if (!existsSync(file)) return;
    state = JSON.parse(readFileSync(file, "utf8"));
    // Firebase account deletion requires a recent sign-in.
    const account = await auth("signInWithPassword", {
        email: state.email, password: state.password, returnSecureToken: true
    });
    console.log("::add-mask::" + account.idToken);
    state.token = account.idToken;
    try {
        if (state.openSlot) {
            try {
                await database(":commit", "POST", { writes: [{
                    delete: projectPath + "/" + state.openSlot.path,
                    currentDocument: { updateTime: state.openSlot.updateTime }
                }] });
            } catch (error) {
                // Leave the slot in place if someone has booked or edited it since setup.
                if (error.message !== "FAILED_PRECONDITION" && error.status !== 404) {
                    console.warn("Could not remove the temporary open slot:", error.message);
                }
            }
        }
        if (state.paths.length) {
            await database(":commit", "POST", { writes: state.paths.map(path => ({ delete: projectPath + "/" + path })) });
        }
    } finally {
        await auth("delete", { idToken: state.token });
    }
}

if (!key || !process.env.RUNNER_TEMP) throw new Error("Missing screenshot setup");
if (process.argv[2] === "prepare") await prepare();
else if (process.argv[2] === "cleanup") await cleanup();
else throw new Error("Expected prepare or cleanup");
