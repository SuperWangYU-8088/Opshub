package com.laigeoffer.pmhub.security;

import com.laigeoffer.pmhub.common.enums.OpsWorkOrderStatusEnum;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

class OpsWorkOrderStateMachineTest {

    @Test
    void supportsNormalExecutionAndVerificationFlow() {
        assertTrue(OpsWorkOrderStatusEnum.READY_TO_EXECUTE.canTransitionTo(OpsWorkOrderStatusEnum.EXECUTING));
        assertTrue(OpsWorkOrderStatusEnum.EXECUTING.canTransitionTo(OpsWorkOrderStatusEnum.PENDING_VERIFY));
        assertTrue(OpsWorkOrderStatusEnum.PENDING_VERIFY.canTransitionTo(OpsWorkOrderStatusEnum.CLOSED));
    }

    @Test
    void supportsRollbackFlow() {
        assertTrue(OpsWorkOrderStatusEnum.EXECUTING.canTransitionTo(OpsWorkOrderStatusEnum.ROLLBACK_REQUIRED));
        assertTrue(OpsWorkOrderStatusEnum.ROLLBACK_REQUIRED.canTransitionTo(OpsWorkOrderStatusEnum.ROLLED_BACK));
        assertTrue(OpsWorkOrderStatusEnum.ROLLED_BACK.canTransitionTo(OpsWorkOrderStatusEnum.CLOSED));
    }

    @Test
    void rejectsApprovalBypassAndClosedReopen() {
        assertFalse(OpsWorkOrderStatusEnum.DRAFT.canTransitionTo(OpsWorkOrderStatusEnum.READY_TO_EXECUTE));
        assertFalse(OpsWorkOrderStatusEnum.APPROVING.canTransitionTo(OpsWorkOrderStatusEnum.EXECUTING));
        assertFalse(OpsWorkOrderStatusEnum.CLOSED.canTransitionTo(OpsWorkOrderStatusEnum.EXECUTING));
    }
}
