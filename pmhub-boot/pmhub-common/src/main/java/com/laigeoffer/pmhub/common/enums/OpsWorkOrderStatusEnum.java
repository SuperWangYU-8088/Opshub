package com.laigeoffer.pmhub.common.enums;

import java.util.Arrays;

/**
 * OpsHub work-order lifecycle status.
 */
public enum OpsWorkOrderStatusEnum {
    DRAFT("DRAFT", "草稿"),
    APPROVING("APPROVING", "审批中"),
    READY_TO_EXECUTE("READY_TO_EXECUTE", "待执行"),
    EXECUTING("EXECUTING", "执行中"),
    PENDING_VERIFY("PENDING_VERIFY", "待验证"),
    ROLLBACK_REQUIRED("ROLLBACK_REQUIRED", "待回滚"),
    ROLLED_BACK("ROLLED_BACK", "已回滚"),
    CLOSED("CLOSED", "已关闭");

    private final String status;
    private final String label;

    OpsWorkOrderStatusEnum(String status, String label) {
        this.status = status;
        this.label = label;
    }

    public String getStatus() {
        return status;
    }

    public String getLabel() {
        return label;
    }

    public boolean canTransitionTo(OpsWorkOrderStatusEnum target) {
        if (target == null) {
            return false;
        }
        switch (this) {
            case READY_TO_EXECUTE:
                return target == EXECUTING;
            case EXECUTING:
                return target == PENDING_VERIFY || target == ROLLBACK_REQUIRED;
            case PENDING_VERIFY:
                return target == CLOSED || target == ROLLBACK_REQUIRED;
            case ROLLBACK_REQUIRED:
                return target == ROLLED_BACK;
            case ROLLED_BACK:
                return target == CLOSED;
            default:
                return false;
        }
    }

    public static OpsWorkOrderStatusEnum fromStatus(String status) {
        return Arrays.stream(values())
                .filter(value -> value.status.equals(status))
                .findFirst()
                .orElse(null);
    }

    public static String getLabelByStatus(String status) {
        OpsWorkOrderStatusEnum value = fromStatus(status);
        return value == null ? status : value.getLabel();
    }
}
