# TransportGoals

An OpenTTD Game Script that gives every company a goal to work towards, with a score shown on their company HQ. Each time a goal is met, a harder one replaces it.

## Goal types

You choose the goal type in the Game Script settings when you start a new game.

### Cargo per vehicle (default)

Each company must deliver a high average amount of cargo per vehicle over 3 months. It rewards running an efficient network rather than simply building more vehicles.

- The first target is 5 cargo units per vehicle.
- Each time it is met, the target goes up by 5.

### Specific cargo type

Each company is given a cargo, such as coal, passengers or goods, and must deliver a set amount of it within 3 months.

- The cargo is picked at random from those that a town or industry on the map accepts, so it works with NewGRF cargo sets.
- Deliveries to towns and industries are counted over the last 3 full months, and progress is shown in the goal list, for example `320 / 500`.
- Each time it is met, the target rises and a different cargo is picked.

## Settings

| Setting | Default | Notes |
| --- | --- | --- |
| Goal type: deliver an amount of a specific cargo type within 3 months | Off | Off uses the cargo per vehicle goal. Set when starting a game. |
| Cargo type goal: starting amount, and how much it rises after each goal | Easy 300, Medium 500, Hard 1000 | 50 to 100,000, in steps of 50. Only used for the specific cargo type goal. |
| Debug: Log level | 1 | Can be changed during a game. |

## Score sign

If a company has built its HQ, a sign next to it shows the company's score. The score is the last goal the company met.

## Installation

1. Download `TransportGoals-v2.zip` from the [latest release](https://github.com/chezokid44/TransportGoals/releases/latest).
2. Unzip it and put the `TransportGoals-v2` folder in your OpenTTD `game` folder:
   - Windows: `Documents\OpenTTD\game`
   - macOS: `~/Documents/OpenTTD/game`
   - Linux: `~/.local/share/openttd/game`
3. Start OpenTTD, open **AI/Game Script Settings** from the main menu, and select **TransportGoals**.
4. Start a new game.

Requires OpenTTD 14 or later.

## Saved games

Goals, scores and cargo progress are kept in saved games. Saves made with version 1 still load in version 2.

## Languages

Goal text is available in English, Dutch, French, German, Russian, Spanish and Swedish. The specific cargo type goal text is currently in English only, and other languages fall back to English until they are translated.

To add or improve a translation, edit the matching file in `lang/`, or add a new one using `lang/english.txt` as a template, and open a pull request.

## Reporting issues

Please report bugs and ideas on the [issues page](https://github.com/chezokid44/TransportGoals/issues). It helps to include your OpenTTD version and any messages from the AI/Game Script debug window (from the Help menu).

## License

MIT. See [LICENSE](LICENSE).
