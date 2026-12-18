# TOUCHLINE production cost controls

## Cloud Functions and Arena

Firebase remains responsible for authentication, Firestore, Arena progression, and rewards backend. `functions/index.js` sets the global maximum to **2 instances** and does not request minimum warm instances. This limits simultaneous capacity; it is not a hard monthly-spend cap. The current Firebase project is on Spark and Cloud Functions API deployment was previously blocked, so Functions deployment and Arena production behavior remain **NOT VERIFIED**. Do not upgrade billing automatically.

## Cloudflare statistics

Match statistics are handled by Cloudflare Workers Free. The current published Free limits are 100,000 requests/day and 10 ms CPU per invocation. Inspect Worker Analytics at least weekly during initial launch and daily during public beta; review request volume, errors, CPU time, and provider usage. Keep API keys in Worker Secrets.

## Google Cloud budget alerts

Budget alerts cannot be created from this checkout because no linked Cloud Billing account or billing credentials are available, and the Firebase project is currently recorded as Spark. Creating a budget requires access to a Cloud Billing account. No billing account was linked or enabled during this work.

Once the project owner links an approved billing account, create a project-scoped, alerts-only monthly budget in Google Cloud Billing → **Budgets & alerts**, with email thresholds at **50%, 80%, and 100%** (and forecast alerts if available). Budget notifications warn about spend; they do not cap spend or stop services. Check the billing dashboard weekly and investigate alerts promptly.

Official Firebase documentation states that Cloud Functions deployment requires the Blaze plan, which is pay-as-you-go after included no-cost quotas. Check the current pricing and service dependencies before enabling it; do not treat the monthly no-cost quota as a guaranteed zero-cost deployment because supporting build/storage products and usage beyond quota can incur charges.
