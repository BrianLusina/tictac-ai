import unittest
from tictacai.game.players import MinimaxComputerPlayer
from tictacai.logic.models import Grid, GameState, Mark


class MinimaxTestCases(unittest.TestCase):
    def setUp(self):
        self.player = MinimaxComputerPlayer(Mark.CROSS, delay_seconds=0)

    def test_takes_the_winning_move(self):
        """
        X can win at cell 6. It is the only move that leads to a win, and it
        is not the first empty cell.
        """
        game_state = GameState(Grid("XO XO    "))

        move = self.player.get_move(game_state)

        self.assertEqual(6, move.cell_index)
        self.assertEqual(Mark.CROSS, move.after_state.winner)

    def test_blocks_the_opponent_from_winning(self):
        """
        O threatens to win at cell 7. Every other move loses, and cell 7 is
        not the first empty cell.
        """
        game_state = GameState(Grid("X   X O O"))

        move = self.player.get_move(game_state)

        self.assertEqual(7, move.cell_index)


if __name__ == "__main__":
    unittest.main()
