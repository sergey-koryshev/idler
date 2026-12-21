# Idler

![image](images/main-window.png)

The application helps you to track your work activity. It stores the activity in local file `Microsoft Access Database` in its folder by default.

## Pre-requirements

You need to have the following components installed in your system before start the application:

- [.NET Framework 4.8](https://dotnet.microsoft.com/en-us/download/dotnet-framework/net48)
- [Microsoft Access Database Engine 2016 Redistributable](https://www.microsoft.com/en-us/download/details.aspx?id=54920)

## Basics

### DataBase file

When you launch the program in first time, it creates new DataBase file in its folder. The file has format `Microsoft Access Database` so you can open it with `Microsoft Access` and make some manual changes or you can create some queries or whatever you need and it will be kept in the file and won't be removed by the `Idler`. You can moved the file in place you need and specify new path in settings.

### Notes

Note represents a single activity. It contains follow properties:

- Category
- Effort
- Description

List of note categories can be managed in Settings window.

You can add new note by controls located at the bottom of the main window. Once you finish to fill all fields just hit `Enter` or press button `+` and the note will be added to a selected date. To select another day you have a few options:

- click on calendar icon and select desired date from appeared popup
- type desired date manually in date input and press enter or change focus
- press buttons `<` and `>` to decrement/increment selected day by one

When you decrement/increment days using corresponding buttons you probably want to skip weekends since they are not supposed to store work notes. You can enable skipping weekends feature in `Settings` and they will be skipped then. Note, in this case you are still able to get a weekend as selected date via another options. And if any weekend has at least one note, it won't be skipped in this case.

When you added notes you want, don't forget to press button `Save Changes` (Ctrl+S) to save all notes to DataBase file. All unsaved notes are marked by the following icons:

- `pen icon` - category, effort or description was changed
- `opposing arrows icon` - only order was changed
- `new document icon` - note was created

To refresh list notes for selected date you can press button `Refresh`, note that if you confirm to refresh list with unsaved changes they will be discharged.

To remove note, click on red cross button which appears when mouse cursor is over a note.

To change note's order, you can drag it by draggable area at the left of the note and drop it in desired place withing the note list.

### Status Bar

Status bar contains information labels and elements to manage application's settings:

- `Background Tasks button` - shows the list of background tasks are running currently
- `Total Effort counter` - shows total effort for all notes for selected date including value from area to add new note
- `Spelling Errors counter` - shows amount of spelling errors across all notes for selected date
- `Lock icon` - blurs/unblurs notes for selected date
- `Bell icon` - enables/disables reminder notifications

### Spellcheck

All input elements related to note's description or category's name can have spellcheck feature enabled. You can turn it on in Settings.

When the feature is enabled, you will be able to see spellings errors in fields mentioned above. Note, that the errors is always shown in area to add new note or category while the errors in particular note's description or category's name is shown only when you have focus in the field. To identify right field where spelling errors are found, `underscored ab letters` icon appears at the right within the field. Additionally total count of spelling errors found in notes of selected day is displayed in status bar.

Language which is used to perform spellcheck is current input language on your PC, and when you change it, the application automatically refreshes results of checking for new input language.

## Advanced Features

### Auto-categorization

Unlock effortless organization with our app’s auto-categorization feature, designed to save you time and keep you focused. As you type a note’s description, the app intelligently analyzes your input and assigns the perfect category in real time. This seamless process ensures your notes are organized without any extra effort. For your peace of mind, all data processing happens securely on your device, keeping your information private and protected.

> Currently, the feature is supported only in area to add new note. To increase accuracy, keep unused categorized hidden. Any change in categories affects auto-categorization logic, so if anything has changed in category description or visibility, please retrain the model in Settings (the `Refresh` icon in auto-categorization feature section).

When you change category manually while auto-categorization feature is enabled, it temporarily disables the feature (you may notice the sparkle icon becomes gray). It will be enabled automatically once you finished adding a note or you can enable it manually bu clicking on the sparkle icon.

### Reminders

This feature helps you to not forget to fill your work progress. Reminder represents Windows Toast notification which is shown up in right bottom corner in accordance with interval specified in settings. You can enable/disable reminders easily right on main window by `bell`-button in status bar.

> Note, that adding new note resets timer and it starts from beginning

### Auto Blur

This feature offers you an ability to automatically blur notes to prevent their exposing. If function is enabled and interval more then 00:00:00 then all notes will be blurred automatically once the interval is reached. To un-blur the notes, you need to click on `Lock` button in status bar, after that the notes will be blur automatically again if no new note is added. Each adding new note makes related timer starts from beginning. To blur notes manually before interval is reached, you need to click on the `Lock` button again.

You can use blur functionality with disabled feature `Auto Blur`, just use `Lock` button to blur/un-blur your notes on demand.

### Export Notes

You can easily export any range of notes to `Microsoft Excel` format. It can be done via top menu `File -> Export...`, you will need only specify date range and path to file to save. It will create table with columns: `Id`, `Category`, `Effort`, `Description` and `Date`. 

If you need some specific structure of result Excel file, you can specify Excel Template in settings and then enable check box `Use Template` before pressing button `Export`. You can specify follow placeholders in the template which will be replaced with corresponding data: `{{notes.Id}}`, `{{notes.Category}}`, `{{notes.Effort}}`, `{{notes.Description}}` and `{{notes.Date}}`. Please see full template specification and examples [here](https://github.com/mini-software/MiniExcel/tree/1.31.1-1.31.2#fill-data-to-excel-template-)

### Work days highlighting

To check that you filled your work progress fully, you can enable work days highlighting in the calendar which appears at date picker on the main window. Following color schema is used:

- `red` - partially filled day (total effort is between `0` and specified `Work Load`)
- `green` - day fully filled (total effort is equal or greater then specified `Work Load`)
- `yellow` - overtime is detected (only when setting `Highlight Overtime` is enabled and total effort is greater then specified `Work Load`)

`Work Load` can be set in application settings. If it equals to `0` then the feature will be disabled, alternatively you can disable it explicitly by unchecking a corresponding check box `Is Enabled`.

### Auto Complete

When the `Auto Complete` feature is enabled, it finds appropriate descriptions while you type in the description field in the area for adding a new note and shows the matching suggestion in the field. The next word of the suggestion is accepted by pressing the `Right Arrow` key on your keyboard. Holding `Left Ctrl` while pressing `Right Arrow` accepts the entire suggestion. The current suggestion is hidden by pressing `Esc`. A description is eligible to be shown as a suggestion if it is the most recent one that starts with the same text you typed in the description field.
