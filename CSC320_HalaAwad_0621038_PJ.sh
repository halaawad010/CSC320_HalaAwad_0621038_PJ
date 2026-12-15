#!/bin/bash  

# Default settings
# Initialize SOURCE_DIR as an empty string, to be set by the user
SOURCE_DIR=""  
# Initialize DESTINATION_DIR as an empty string, to be set by the user
DESTINATION_DIR=""  
# Set an absolute path for the log file
LOG_FILE="/home/user/backup_sync.log"  
# Set default compression option to false
COMPRESS=false  

# Check dependencies
# Define a function to check if required commands are available
check_dependencies() {  
    # Loop through required commands
    for cmd in rsync zenity tar gzip; do  
         # Check if the command is installed
        if ! command -v "$cmd" &>/dev/null; then 
            # Print a message if a command is missing
            echo "$cmd could not be found, please install it."  
             # Exit the script if a dependency is missing
            exit 1 
        fi
    done
}

# Logging function
 # Define a function to log messages with a timestamp
log_message() {  
    # Append timestamped message to the log file
    echo "$(date +'%Y-%m-%d %H:%M:%S') - $1" >> "$LOG_FILE"  
}

# Error handling
# Define a function to handle errors and exit the script
error_exit() {  
    # Log the error message
    log_message "Error: $1"  
    # Exit the script with an error
    exit 1  
}

# Define a function to compress files
compress_files() {  
     # Log the start of the compression process
    log_message "Compressing files in $SOURCE_DIR" 

    # Define the compressed file path
    # Set compressed file name by adding ".tar.gz" extension
    local compressed_file="${SOURCE_DIR%/}.tar.gz"  

    # Check if compressed file already exists
    if [ -f "$compressed_file" ]; then  
        # Remove the existing compressed file if present
        rm "$compressed_file"  
    fi

    # Use pigz if available for faster compression, or fallback to gzip
     # Check if pigz command is available
    if command -v pigz &>/dev/null; then 
        # Use pigz for faster compression
        tar -cf - -C "$(dirname "$SOURCE_DIR")" "$(basename "$SOURCE_DIR")" | pigz > "$compressed_file"  
    else
        # Use gzip if pigz is not available
        tar -czf "$compressed_file" -C "$(dirname "$SOURCE_DIR")" "$(basename "$SOURCE_DIR")"  
    fi

    # Verify if the compressed file was created successfully
    if [ -f "$compressed_file" ]; then 
        # Update SOURCE_DIR to point to the compressed archive if needed
        SOURCE_DIR="$compressed_file"  
        # Log a success message
        log_message "Compression completed successfully."  
    else
        # Log an error and exit if compression failed
        error_exit "Compression failed. Check permissions and available space."  
    fi
}

# Define a function to handle backup and synchronization
perform_backup_sync() {  
     # Log the start of the process
    log_message "Starting backup and synchronization from $SOURCE_DIR to $DESTINATION_DIR"  

    # # Run rsync with logging
    if rsync -av --info=progress2 --bwlimit=50000 --delete "$SOURCE_DIR" "$DESTINATION_DIR" >> "$LOG_FILE" 2>&1; then  
        # Log a success message if rsync is successful
        log_message "Backup and synchronization completed successfully."
    else
        # Log an error and exit if rsync fails
        error_exit "rsync failed. Check permissions or connectivity to destination."  
    fi
}

# Define a function to display a GUI for user input using Zenity
zenity_gui() {  
    # Collect source and destination directories
    # Prompt user to select source directory
    SOURCE_DIR=$(zenity --file-selection --directory --title="Select Source Directory") 
    # Check if no directory was selected
    if [ -z "$SOURCE_DIR" ]; then  
         # Show an error message
        zenity --error --text="No source directory selected. Exiting." 
        # Exit the script if no source directory is selected
        exit 1  
    fi

    # Prompt user to select destination directory
    DESTINATION_DIR=$(zenity --file-selection --directory --title="Select Destination Directory")  
    # Check if no directory was selected
    if [ -z "$DESTINATION_DIR" ]; then  
         # Show an error message
        zenity --error --text="No destination directory selected. Exiting." 
        # Exit the script if no destination directory is selected
        exit 1  
    fi

    # Ask if user wants to compress files
    if zenity --question --text="Do you want to compress files before backing up?"; then  
       # Set COMPRESS to true if the user selects compression
        COMPRESS=true  
    fi
}

# Define the main function for the script
main() {  
    # Call the function to check dependencies
    check_dependencies  
    # Call the GUI function to gather user input
    zenity_gui  

    # Check if compression was selected
    if [ "$COMPRESS" = true ]; then 
        # Call the compression function if needed
        compress_files  
    fi
    
    # Call the function to perform backup and synchronization
    perform_backup_sync  
    # Show a success message
    zenity --info --text="Backup and synchronization completed successfully. Check log at $LOG_FILE." 
}

# Call the main function to start script execution
main  
