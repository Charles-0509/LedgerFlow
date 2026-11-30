package com.dailyfinance.common;

import com.dailyfinance.security.AuthRateLimiter;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.HttpStatusCode;
import org.springframework.http.ResponseEntity;
import org.springframework.validation.FieldError;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.context.request.WebRequest;
import org.springframework.web.servlet.mvc.method.annotation.ResponseEntityExceptionHandler;

import java.time.format.DateTimeParseException;

@RestControllerAdvice
public class GlobalExceptionHandler extends ResponseEntityExceptionHandler {
    private static final Logger log = LoggerFactory.getLogger(GlobalExceptionHandler.class);

    @ExceptionHandler(BusinessException.class)
    @ResponseStatus(HttpStatus.BAD_REQUEST)
    public ApiResponse<Void> handleBusinessException(BusinessException exception) {
        return ApiResponse.fail(messageOrDefault(exception, "Business request failed"));
    }

    @Override
    protected ResponseEntity<Object> handleMethodArgumentNotValid(MethodArgumentNotValidException exception,
            HttpHeaders headers, HttpStatusCode status, WebRequest request) {
        FieldError error = exception.getBindingResult().getFieldError();
        String message = error == null ? "请求参数无效" : error.getDefaultMessage();
        return new ResponseEntity<>(ApiResponse.fail(message), headers, status);
    }

    @Override
    protected ResponseEntity<Object> handleExceptionInternal(Exception exception, Object body,
            HttpHeaders headers, HttpStatusCode status, WebRequest request) {
        String message = switch (status.value()) {
            case 400 -> "请求参数或请求正文无效";
            case 404 -> "请求的资源不存在";
            case 405 -> "请求方法不受支持";
            case 415 -> "请求内容类型不受支持";
            default -> "请求处理失败";
        };
        if (status.is5xxServerError()) {
            log.error("Unhandled MVC request error", exception);
        }
        return super.handleExceptionInternal(exception, ApiResponse.fail(message), headers, status, request);
    }

    @ExceptionHandler(DateTimeParseException.class)
    @ResponseStatus(HttpStatus.BAD_REQUEST)
    public ApiResponse<Void> handleDateParseException() {
        return ApiResponse.fail("日期或月份格式无效");
    }

    @ExceptionHandler(AuthRateLimiter.LimitExceeded.class)
    public ResponseEntity<ApiResponse<Void>> handleRateLimit(AuthRateLimiter.LimitExceeded exception) {
        return ResponseEntity.status(HttpStatus.TOO_MANY_REQUESTS)
                .header(HttpHeaders.RETRY_AFTER, Long.toString(exception.retryAfterSeconds()))
                .body(ApiResponse.fail("请求过于频繁，请稍后再试"));
    }

    @ExceptionHandler(Exception.class)
    @ResponseStatus(HttpStatus.INTERNAL_SERVER_ERROR)
    public ApiResponse<Void> handleException(Exception exception) {
        log.error("Unhandled request error", exception);
        return ApiResponse.fail("服务暂时不可用，请稍后重试");
    }

    private String messageOrDefault(Exception exception, String fallback) {
        return exception.getMessage() == null || exception.getMessage().isBlank() ? fallback : exception.getMessage();
    }
}
