// Video 6, the fix: the trigger only collects who was deactivated and who
// their manager is, then hands the Opportunity work to a Queueable, which
// runs in its own transaction, so no Mixed DML.
trigger ReassignDealsTrigger on User(after update) {
  // COLLECT reps who were just deactivated and have a manager
  Map<Id, Id> managerByRep = new Map<Id, Id>();
  for (User u : Trigger.new) {
    Boolean deactivated = !u.IsActive && Trigger.oldMap.get(u.Id).IsActive;
    if (deactivated && u.ManagerId != null) {
      managerByRep.put(u.Id, u.ManagerId);
    }
  }
  if (managerByRep.isEmpty()) {
    return;
  }
  // HAND OFF: the Opportunity DML runs later, in a new transaction
  System.enqueueJob(new ReassignDealsJob(managerByRep));
}
