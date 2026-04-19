from abc import ABC, abstractmethod


class IncidentGenerator(ABC):
    """
    Abstract Base Class (Interface) for all MDE lab incident generators.
    """

    @property
    @abstractmethod
    def name(self) -> str:
        """Returns the human-readable name of the incident."""
        pass

    @abstractmethod
    def generate(self) -> bool:
        """
        Executes the incident logic.
        Must return True if successful, False if it failed.
        """
        pass
