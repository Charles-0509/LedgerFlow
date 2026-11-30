package com.dailyfinance.mapper;

import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

@Mapper
public interface AuthSessionMapper {
    @Insert("""
            INSERT INTO auth_session (token_hash, user_id, expires_at)
            VALUES (#{tokenHash}, #{userId}, UTC_TIMESTAMP() + INTERVAL 24 HOUR)
            """)
    void insert(@Param("tokenHash") byte[] tokenHash, @Param("userId") Long userId);

    @Select("""
            SELECT session.user_id
            FROM auth_session session JOIN `user` u ON u.id = session.user_id
            WHERE session.token_hash = #{tokenHash} AND session.expires_at > UTC_TIMESTAMP()
              AND u.status = 1
            """)
    Long findActiveUser(@Param("tokenHash") byte[] tokenHash);

    @Delete("DELETE FROM auth_session WHERE token_hash = #{tokenHash}")
    void delete(@Param("tokenHash") byte[] tokenHash);

    @Delete("DELETE FROM auth_session WHERE expires_at <= UTC_TIMESTAMP()")
    void deleteExpired();
}
