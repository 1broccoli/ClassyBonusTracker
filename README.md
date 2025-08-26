# Classy Bonus Tracker

A sophisticated raid management and bonus tracking addon for World of Warcraft Classic Era.

## Overview

**Classy Bonus Tracker** helps raid leaders and guild officers efficiently track and distribute bonus items, loot priority, and player equipment across multiple raid teams and events. Whether you're managing DKP systems, loot councils, or achievement tracking, this addon provides the tools you need to stay organized.

## Features

### 🎯 Multi-Dataset Management
- **Unlimited Datasets**: Create as many named datasets as you need for different raids, events, or teams
- **Tabbed Interface**: Switch between datasets with an intuitive tabbed interface
- **Dataset Organization**: Rename datasets and track creation/modification timestamps
- **Dual Format Support**: Works with both legacy CSV format and modern class-based structure

### ⚔️ Class-Based Organization
- **Automatic Class Sorting**: Players are organized by their WoW class (Druid, Hunter, Mage, Priest, Rogue, Shaman, Warlock, Warrior)
- **Item Tracking**: Track up to 3 bonus items per player with detailed bonus values
- **Visual Display**: Class-colored names for easy identification
- **Smart Management**: Easy add/remove functionality for players and items

### 📊 Data Import/Export
- **CSV Import**: Import existing spreadsheet data via CSV format
- **CSV Export**: Export datasets for external analysis or backup
- **Data Validation**: Automatic sanitization and error checking
- **Legacy Support**: Backward compatibility with older data formats

### 💬 Advanced Communication
- **Flexible Announcements**: Announce specific classes or all classes to various chat channels
- **Smart Messaging**: Anti-spam delays and proper message ordering
- **Data Sharing**: Share datasets with other players running the addon
- **Real-time Sync**: Synchronization between raid members

### ✏️ Comprehensive Editing
- **Live Editing**: Modify player items and bonus values in real-time
- **Dataset Management**: Edit names, add/remove players dynamically
- **Data Protection**: Validation ensures data integrity
- **Undo-Safe**: Proper error handling prevents data loss

### 🎮 User-Friendly Interface
- **Clean GUI**: Built with the robust Ace3 framework
- **Quick Access**: Minimap button and slash commands
- **Clear Feedback**: Contextual error messages and status updates
- **Responsive Design**: Scales properly across different screen sizes

## Installation

1. Download the addon files
2. Extract to your `World of Warcraft\_classic_era_\Interface\AddOns\` folder
3. Restart World of Warcraft or reload your UI (`/reload`)
4. Look for the minimap button or use `/cbt` to get started

## Usage

### Getting Started
- **Open Main Window**: Click the minimap button or use `/cbt`
- **Create Dataset**: Click "New Dataset" and choose between Legacy CSV or Class-Based format
- **Add Players**: Use the "Add Player" button to add raid members to classes
- **Track Items**: Add up to 3 items per player with bonus values

### Slash Commands
- `/cbt` - Open main window
- `/cbt import` - Open CSV import window
- `/cbt export` - Open export window
- `/cbt share` - Open sharing window
- `/cbt options` - Open options (when implemented)

### Announcements
1. Select a dataset tab
2. Click "Announce" button
3. Choose "All Classes" or "Specific Class"
4. Select your preferred chat channel (Raid, Party, Guild, etc.)
5. Messages are sent automatically with proper spacing

### Data Management
- **Switch Datasets**: Click on dataset tabs to switch between different data sets
- **Rename Datasets**: Right-click on tabs or use the edit function
- **Import CSV**: Use the import function to bring in spreadsheet data
- **Export Data**: Create backups or share data externally

## Use Cases

### Raid Leaders
- Track DKP assignments and spending
- Monitor loot priority across classes
- Coordinate resistance gear for specific encounters
- Manage consumable assignments

### Guild Officers
- Organize multiple raid teams
- Share attendance data between officers
- Track performance metrics
- Coordinate between different raid IDs

### Loot Councils
- Maintain current gear tracking
- Coordinate distribution decisions
- Share priority lists with the team
- Track upgrade priorities

### Achievement Hunters
- Monitor completion across characters
- Track progress on long-term goals
- Coordinate group achievements
- Share completion status

## Data Formats

### Class-Based Format (Recommended)
- Modern structure with class organization
- Built-in validation and error checking
- Supports real-time editing
- Optimized for announcements

### Legacy CSV Format
- Backward compatibility with spreadsheets
- Import existing data easily
- Export for external analysis
- Read-only editing interface

## Communication Features

### Sharing
- Share entire datasets with other addon users
- Real-time synchronization during raids
- Automatic conflict resolution
- Secure data transmission

### Announcements
- Class-specific or full roster announcements
- Multiple chat channel support
- Anti-spam protection with message delays
- Formatted output for readability

## Technical Details

- **Framework**: Built on Ace3 library for stability and performance
- **Storage**: Uses Ace3 DB for reliable data persistence
- **Communication**: Secure addon communication protocols
- **Interface**: Compatible with WoW Classic Era interface

## Support

### Troubleshooting
- Use `/reload` if the addon appears unresponsive
- Check that all required library files are present
- Verify saved variables are loading properly
- Clear cache if experiencing sync issues

### Known Limitations
- Legacy datasets have limited editing capabilities
- Maximum of 3 items per player in class-based format
- Communication requires other users to have the addon installed

## Version History

### v2.1.0 (Current)
- Multi-dataset support with tabbed interface
- Class-based organization system
- Advanced communication and sharing
- Comprehensive editing capabilities
- Dataset renaming functionality
- Improved error handling and validation

### v1.0.0 (Legacy)
- Basic CSV import/export functionality
- Simple data storage
- Basic announcement features

## Contributing

This addon was designed to be extensible and maintainable. The codebase is well-documented and follows Lua best practices for World of Warcraft addon development.

## License

Created for the World of Warcraft Classic Era community. Free to use and modify for personal and guild purposes.

---

**Happy Raiding!** 🏹⚔️🛡️
