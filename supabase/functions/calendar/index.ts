// Calendar sync is switched off for now. The full version is in git history (before "Remove calendar sync").
Deno.serve(() => new Response("Calendar sync is not available right now", { status: 410 }));
