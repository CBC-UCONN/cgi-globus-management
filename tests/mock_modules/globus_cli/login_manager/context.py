class LoginContext:
    def __init__(self, *, login_command, error_message):
        self.login_command = login_command
        self.error_message = error_message