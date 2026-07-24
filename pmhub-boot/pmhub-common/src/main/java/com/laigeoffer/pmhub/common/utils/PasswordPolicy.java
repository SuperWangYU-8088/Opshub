package com.laigeoffer.pmhub.common.utils;

import com.laigeoffer.pmhub.common.exception.ServiceException;

import java.util.Arrays;
import java.util.List;
import java.util.Locale;

/**
 * Server-side password policy shared by account management endpoints.
 */
public final class PasswordPolicy {

    private static final int MIN_LENGTH = 8;
    private static final int MAX_LENGTH = 64;
    private static final List<String> COMMON_PASSWORDS = Arrays.asList(
            "12345678", "password", "password123", "admin123", "qwerty123", "opshub123"
    );

    private PasswordPolicy() {
    }

    public static void validate(String username, String password) {
        if (StringUtils.isBlank(password)) {
            throw new ServiceException("新密码不能为空");
        }
        if (password.length() < MIN_LENGTH || password.length() > MAX_LENGTH) {
            throw new ServiceException("新密码长度必须在8到64个字符之间");
        }
        if (password.chars().anyMatch(Character::isWhitespace)) {
            throw new ServiceException("新密码不能包含空白字符");
        }
        if (!password.chars().anyMatch(Character::isLetter)
                || !password.chars().anyMatch(Character::isDigit)) {
            throw new ServiceException("新密码必须同时包含字母和数字");
        }
        String normalized = password.toLowerCase(Locale.ROOT);
        if (COMMON_PASSWORDS.contains(normalized)) {
            throw new ServiceException("新密码过于简单，请更换密码");
        }
        if (StringUtils.isNotBlank(username)
                && username.length() >= 3
                && normalized.contains(username.toLowerCase(Locale.ROOT))) {
            throw new ServiceException("新密码不能包含登录账号");
        }
    }
}
