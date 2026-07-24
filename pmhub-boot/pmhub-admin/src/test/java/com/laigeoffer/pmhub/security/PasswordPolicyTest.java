package com.laigeoffer.pmhub.security;

import com.laigeoffer.pmhub.common.exception.ServiceException;
import com.laigeoffer.pmhub.common.utils.PasswordPolicy;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.junit.jupiter.api.Assertions.assertThrows;

class PasswordPolicyTest {

    @Test
    void acceptsPasswordWithLettersAndDigits() {
        assertDoesNotThrow(() -> PasswordPolicy.validate("operator", "Release2026Secure"));
    }

    @Test
    void rejectsEmptyOrShortPassword() {
        assertThrows(ServiceException.class, () -> PasswordPolicy.validate("operator", ""));
        assertThrows(ServiceException.class, () -> PasswordPolicy.validate("operator", "abc123"));
    }

    @Test
    void rejectsPasswordWithoutRequiredCharacterGroups() {
        assertThrows(ServiceException.class, () -> PasswordPolicy.validate("operator", "abcdefghijk"));
        assertThrows(ServiceException.class, () -> PasswordPolicy.validate("operator", "12345678901"));
    }

    @Test
    void rejectsPasswordContainingUsername() {
        assertThrows(ServiceException.class, () -> PasswordPolicy.validate("operator", "Operator2026"));
    }
}
