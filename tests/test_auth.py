import auth


def test_check_login_outcomes(monkeypatch, tmp_path):
    temp_users = tmp_path / "users.json"
    monkeypatch.setattr(auth, "USERS_FILE", temp_users)

    assert auth.register("pilot@sky.com", "Secret@123") == "ok"

    assert auth.check_login("pilot@sky.com", "Secret@123") == "ok"
    assert auth.check_login("missing@sky.com", "Secret@123") == "no_user"
    assert auth.check_login("pilot@sky.com", "WrongPass") == "bad_pass"
    assert temp_users.exists()
