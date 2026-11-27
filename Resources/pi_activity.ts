import { renameSync, writeFileSync } from "node:fs";

export default function (pi: { on: (event: string, handler: () => void) => void }) {
  const destination = process.env.NOTCH_ACTIVITY_FILE;
  if (!destination) return;

  function report(state: string) {
    try {
      const temporary = destination + ".next";
      writeFileSync(temporary, state, { mode: 0o600 });
      renameSync(temporary, destination);
    } catch {
      // Status reporting must never interrupt the agent.
    }
  }

  pi.on("agent_start", () => report("working"));
  pi.on("agent_end", () => report("done"));
  pi.on("session_shutdown", () => report("idle"));
}
