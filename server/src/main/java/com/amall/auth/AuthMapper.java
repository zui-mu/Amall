package com.amall.auth;

import com.amall.auth.dto.SessionUserRow;
import com.amall.auth.dto.UserRow;
import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.apache.ibatis.annotations.Update;

@Mapper
public interface AuthMapper {

    @Select("SELECT id, account, password_hash, nickname, avatar_url, status "
            + "FROM users WHERE account = #{account} AND status = 'ACTIVE'")
    UserRow selectActiveUserByAccount(@Param("account") String account);

    @Insert("INSERT INTO user_sessions (user_id, token_hash, expires_at) "
            + "VALUES (#{userId}, #{tokenHash}, DATE_ADD(NOW(3), INTERVAL 7 DAY))")
    int insertSession(@Param("userId") long userId, @Param("tokenHash") String tokenHash);

    @Select("SELECT s.id AS session_id, s.user_id AS user_id, s.expires_at AS expires_at, "
            + "u.account AS account, u.nickname AS nickname, u.avatar_url AS avatar_url "
            + "FROM user_sessions s JOIN users u ON u.id = s.user_id "
            + "WHERE s.token_hash = #{tokenHash} AND s.revoked_at IS NULL "
            + "AND s.expires_at > NOW(3) AND u.status = 'ACTIVE'")
    SessionUserRow selectActiveSessionByTokenHash(@Param("tokenHash") String tokenHash);

    @Update("UPDATE user_sessions SET revoked_at = NOW(3) "
            + "WHERE id = #{sessionId} AND revoked_at IS NULL")
    int revokeSession(@Param("sessionId") long sessionId);
}
