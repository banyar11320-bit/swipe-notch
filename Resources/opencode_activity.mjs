import { renameSync, writeFileSync } from "node:fs";

export const NotchActivity = async () => {
  const destination = process.env.NOTCH_ACTIVITY_FILE;
  const working = new Set();

  function report(state) {
    if (!destination) return;
    try {
      const temporary = destination + ".next";
      writeFileSync(temporary, state, { mode: 0o600 });
      renameSync(temporary, destination);
    } catch {
      // Status reporting must never interrupt the agent.
    }
  }

  return {
    event: async ({ event }) => {
      const properties = event.properties ?? {};
      const id = properties.sessionID ?? properties.sessionId;
      if (!id) return;
      if (event.type === "session.execution.started" ||
          (event.type === "session.status" && ["busy", "retry"].includes(properties.status?.type))) {
        working.add(id);
        report("working");
        return;
      }
      const failure = ["session.error", "session.execution.failed"].includes(event.type);
      const idle = ["session.idle", "session.execution.succeeded", "session.execution.interrupted"].includes(event.type) ||
        (event.type === "session.status" && properties.status?.type === "idle");
      if ((failure || idle) && working.delete(id) && working.size === 0) {
        report(failure ? "error" : "done");
      }
    }
  };
};
