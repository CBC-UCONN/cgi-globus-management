class MissingLoginError(ValueError):
    def __init__(self, missing_servers):
        self.missing_servers = missing_servers