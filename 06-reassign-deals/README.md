# Video 6: Mixed DML, move a deactivated user's deals to their manager

**The question:** when a sales rep is deactivated, move their open Opportunities to their manager and give the manager a Task to review them. Closed deals keep their owner, and a rep with no manager is skipped.

| File | What it is |
|---|---|
| [ReassignDealsFirstTry.trigger](force-app/main/default/triggers/ReassignDealsFirstTry.trigger) | Priya's first try: an `after update` trigger on User that updates the rep's Opportunities in the same transaction. Deactivating the rep fails with `MIXED_DML_OPERATION`, and the whole save rolls back. (It would also move closed deals, and give the deals of a rep with no manager a blank owner, which Salesforce rejects.) |
| [ReassignDealsTrigger.trigger](force-app/main/default/triggers/ReassignDealsTrigger.trigger) | The fix, first half: collects the reps who were just deactivated and have a manager, then hands the work to a Queueable with `System.enqueueJob` |
| [ReassignDealsJob.cls](force-app/main/default/classes/ReassignDealsJob.cls) | The fix, second half: a Queueable that runs in its own transaction, queries the reps' open deals once, moves them to the manager and inserts one Task per rep, owned by the manager (a Task's `WhoId` can't be a User) |
| [ReassignDealsTriggerTest.cls](force-app/main/default/classes/ReassignDealsTriggerTest.cls) | Five tests: open deals move and closed ones stay, 201 reps deactivated in one update (two trigger chunks, two jobs), two reps with two managers, a rep with no manager, and an edit that isn't a deactivation. Users are inserted and deactivated inside `System.runAs`, and `Test.stopTest()` runs the queued job |
| [scripts/](scripts/) | `make-arjun.apex` to make the video's sales rep in your org, the demo steps from the video, and `use.sh` to switch between the two triggers |

## Run it

From the repo's top folder, with your practice org as the default (see the main README):

```bash
sf project deploy start --source-dir 06-reassign-deals/force-app
```

This deploys both triggers with the fix switched on, the Queueable and the tests.

### Make Arjun, the video's sales rep

Arjun Mehta is made up, so he isn't in your org yet. `make-arjun.apex` makes him: an active Standard User whose manager is you, with a made-up email (`arjun.mehta@example.com`), a username built from your org's ID (usernames are unique across every Salesforce org) and no welcome email. Then `reset.apex` gives him four deals on a new account, Sharma Traders: three open and one Closed Won.

```bash
sf apex run --file 06-reassign-deals/scripts/make-arjun.apex  # Arjun Mehta made: active Standard User, his manager is you
sf apex run --file 06-reassign-deals/scripts/reset.apex       # Annual Support, Cloud Migration, POS Upgrade (open) and Old Hardware (Closed Won), all Arjun's
```

Run them one at a time, in this order. `make-arjun.apex` changes a User's `IsActive`, so it has to run on its own: with Opportunity DML in the same transaction, it would hit the very Mixed DML error this video is about. If Salesforce refuses to save Arjun, the script prints `Arjun was not saved:` and the reason.

**Arjun needs a free Salesforce licence.** A free Developer Edition org has two: you use one, and Arjun takes the other. If none is free, the script changes nothing and prints `No free Salesforce licence (2 of 2 used), so Arjun was not made.` You can see the count in Setup → Company Information → User Licenses, on the Salesforce row. To free one, deactivate a practice user you don't need any more in Setup → Users (never yourself), or sign up for a new free Developer Edition org. Deactivating Arjun in the demo below gives his licence back.

### See each version for yourself

```bash
# Priya's first try
06-reassign-deals/scripts/use.sh first-try
sf apex run --file 06-reassign-deals/scripts/deactivate.apex  # Arjun deactivated: FAILED - CANNOT_INSERT_UPDATE_ACTIVATE_ENTITY ... MIXED_DML_OPERATION
sf apex run --file 06-reassign-deals/scripts/check.apex       # Arjun active: true, and all 4 deals still his (the whole save rolled back)

# The Task trap: can a Task's WhoId point at a User?
sf apex run --file 06-reassign-deals/scripts/task-whoid.apex  # Task with WhoId = a User: FAILED - FIELD_INTEGRITY_EXCEPTION

# The fix
06-reassign-deals/scripts/use.sh fix
sf apex run --file 06-reassign-deals/scripts/deactivate.apex  # Arjun deactivated: saved
sf apex run --file 06-reassign-deals/scripts/check.apex       # the 3 open deals are now yours, Old Hardware stays Arjun's, 1 Task for you
sf apex run test --class-names ReassignDealsTriggerTest --code-coverage --result-format human --wait 20
```

What you should see, from a run in a practice org. Only the `USER_DEBUG` messages are shown; the CLI prints each `|` inside a message as `&#124;`, and your record IDs and your name will be different.

The first try's `deactivate.apex`:

```
Arjun deactivated: FAILED - CANNOT_INSERT_UPDATE_ACTIVATE_ENTITY: ReassignDealsFirstTry: execution of AfterUpdate

caused by: System.DmlException: Update failed. First exception on row 0 with id 006...; first error: MIXED_DML_OPERATION, DML operation on setup object is not permitted after you have updated a non-setup object (or vice versa): Opportunity, original object: User: []
```

The first try's `check.apex`:

```
Arjun active: true
Annual Support | Negotiation/Review | owner: Arjun Mehta
Cloud Migration | Qualification | owner: Arjun Mehta
Old Hardware | Closed Won | owner: Arjun Mehta
POS Upgrade | Proposal/Price Quote | owner: Arjun Mehta
```

`task-whoid.apex`:

```
Task with WhoId = a User: FAILED - FIELD_INTEGRITY_EXCEPTION: Name ID: id value of incorrect type: 005... (WhoId)
```

The fix's `check.apex` (the Queueable runs a moment after the deactivation is saved; it had finished by the time `check.apex` ran. If the open deals are still Arjun's, the job hasn't run yet: wait a few seconds and run `check.apex` again):

```
Arjun active: false
Annual Support | Negotiation/Review | owner: <your name>
Cloud Migration | Qualification | owner: <your name>
Old Hardware | Closed Won | owner: Arjun Mehta
POS Upgrade | Proposal/Price Quote | owner: <your name>
Task: Review 3 deals from Arjun Mehta | owner: <your name>
Last ReassignDealsJob: Completed, errors: 0
```

`check.apex` prints the last `ReassignDealsJob` it finds, so on a second run of the demo the first try's check shows the earlier run's job too.

The tests (the one that deactivates 201 reps takes about two minutes):

```
=== Test Results
TEST NAME                                                           OUTCOME  MESSAGE  RUNTIME (MS)
──────────────────────────────────────────────────────────────────  ───────  ───────  ────────────
ReassignDealsTriggerTest.deactivates201RepsInOneUpdate              Pass              121398
ReassignDealsTriggerTest.movesOpenDealsToManagerAndKeepsClosedOnes  Pass              957
ReassignDealsTriggerTest.otherEditsMoveNothing                      Pass              212
ReassignDealsTriggerTest.repWithNoManagerKeepsDeals                 Pass              617
ReassignDealsTriggerTest.twoRepsWithTwoManagersInOneUpdate          Pass              1428

=== Apex Code Coverage by Class
CLASSES               PERCENT  UNCOVERED LINES
────────────────────  ───────  ───────────────
ReassignDealsJob      100%
ReassignDealsTrigger  100%
...
Outcome              Passed
```

If other videos' triggers are in your org, they show up in the coverage table too. The tests make their own users, so they don't need a free licence.

### Run the demo again

Switch Arjun back on and give him his deals back, again as two separate runs:

```bash
sf apex run --file 06-reassign-deals/scripts/make-arjun.apex  # Arjun Mehta switched back on: active Standard User, his manager is you
sf apex run --file 06-reassign-deals/scripts/reset.apex
```

`reset.apex` deletes and recreates the accounts named Sharma Traders and Gupta Stores, and deletes Tasks whose subject reads "Review ... deals from ...", so run it only in a practice org. Salesforce never deletes a user, so Arjun stays in your org; leave him inactive when you're done and his licence is free again.

**Homework from the video:** Arjun and his manager are deactivated in the same update. Where would Arjun's deals go, what will Salesforce say, and how would you fix it?
