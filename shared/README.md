# Shared Directory

This directory (`./shared`) is mounted to `/data/shared` inside the n8n container, allowing easy file exchange between your host machine and n8n workflows.

## How It Works

- **Host Path**: `./shared/` (this directory)
- **Container Path**: `/data/shared/`
- **Any file you place here** is accessible from both your machine and n8n workflows

## Use Cases

### 1. Import Data Files

Place CSV, JSON, Excel, or text files here to process them in workflows.

**Example:**
```bash
# On your machine
cp ~/Downloads/customers.csv ./shared/

# In n8n workflow
# Use "Read Binary File" node with path: /data/shared/customers.csv
# Or "Spreadsheet File" node with path: /data/shared/customers.csv
```

### 2. Export Workflow Results

Save workflow outputs to files that you can access on your machine.

**Example workflow:**
```
HTTP Request → Process Data → Write Binary File
                               Path: /data/shared/results.json
```

Then access `./shared/results.json` on your machine.

### 3. Process Images or PDFs

Place images or PDFs here for processing with n8n's file handling nodes.

**Example:**
```bash
# Copy PDFs to shared directory
cp ~/Documents/*.pdf ./shared/

# In n8n:
# - Use "Read Binary Files" node with path: /data/shared/*.pdf
# - Process with AI nodes, extract text, etc.
# - Save results back to /data/shared/extracted/
```

### 4. Batch Processing

Create batch workflows that process all files in the shared directory.

**Example workflow:**
```
Schedule Trigger (daily)
  → List Files (path: /data/shared/input/)
  → For Each File
      → Read File
      → Transform Data
      → Write File (path: /data/shared/output/)
```

### 5. Export/Import Workflows

Use the shared directory to store workflow exports.

```bash
# Export workflows
./scripts/export-workflows.sh ./shared/my-workflows.json

# Import workflows (on another machine/instance)
./scripts/import-workflows.sh ./shared/my-workflows.json
```

## Common n8n File Paths

When referencing files in n8n workflows, use these paths:

| Purpose | n8n Path | Your Machine Path |
|---------|----------|-------------------|
| Read file | `/data/shared/input.csv` | `./shared/input.csv` |
| Write file | `/data/shared/output.json` | `./shared/output.json` |
| List directory | `/data/shared/` | `./shared/` |
| Subdirectory | `/data/shared/imports/data.xlsx` | `./shared/imports/data.xlsx` |

## Examples by Node Type

### Read Binary File
```
Path: /data/shared/document.pdf
```

### Write Binary File
```
Path: /data/shared/output/{{ $json.filename }}
```

### Spreadsheet File
```
File Path: /data/shared/data.xlsx
```

### Read/Write Files (multiple)
```
Directory: /data/shared/batch/
File Mask: *.csv
```

### Execute Command (with file)
```
Command: python3 /data/shared/scripts/process.py
```

## Organizing Files

Consider organizing your shared files by purpose:

```
shared/
├── README.md (this file)
├── input/           # Files to be processed
│   ├── daily-data.csv
│   └── imports/
├── output/          # Workflow results
│   ├── reports/
│   └── exports/
├── scripts/         # Python, Node.js scripts
│   └── process.py
├── templates/       # Templates for workflows
│   └── email-template.html
└── workflows/       # Workflow exports
    └── backup-2024-01-01.json
```

## Best Practices

1. **Use Subdirectories**: Organize files by type or workflow
2. **Clean Up Regularly**: Remove old files to save disk space
3. **Consistent Naming**: Use clear, consistent file naming conventions
4. **Watch Permissions**: Ensure files have read/write permissions (chmod 644)
5. **Gitignore**: The shared directory is gitignored by default (except this README)

## Workflow Examples

### Example 1: CSV to JSON Converter

**Workflow:**
1. Schedule Trigger (runs daily)
2. Read Binary Files node: `/data/shared/input/*.csv`
3. Spreadsheet File node: Convert CSV to JSON
4. Write Binary File node: `/data/shared/output/converted-{{ $now.toFormat('yyyy-MM-dd') }}.json`

**Usage:**
- Drop CSV files in `./shared/input/`
- Converted JSON appears in `./shared/output/`

### Example 2: Image Processing

**Workflow:**
1. Webhook Trigger
2. Read Binary File: `/data/shared/uploads/{{ $json.filename }}`
3. AI Node: Analyze image
4. Write File: `/data/shared/results/{{ $json.filename }}.txt`

**Usage:**
- Upload images to `./shared/uploads/`
- Results saved to `./shared/results/`

### Example 3: Report Generator

**Workflow:**
1. HTTP Request to API
2. Process/Transform Data
3. Function node to generate HTML
4. Write Binary File: `/data/shared/reports/daily-report-{{ $now.toFormat('yyyy-MM-dd') }}.html`

**Usage:**
- Reports automatically saved to `./shared/reports/`
- Open in browser or email as attachment

## Tips

- **Large Files**: Be mindful of disk space when processing large files
- **File Locking**: Close files on host before n8n processes them
- **Real-time**: Changes to files are immediately visible to both host and container
- **Backups**: Files in shared/ are NOT included in data backups (add to backup script if needed)

## Troubleshooting

### File not found in n8n
- Check file exists in `./shared/` on host machine
- Verify path starts with `/data/shared/` in n8n
- Check file permissions: `ls -l ./shared/`

### Permission denied
```bash
# Fix permissions
chmod -R 755 ./shared
```

### File changes not reflected
- Docker Desktop: May need to restart due to file watching
- Files should be immediately available, no restart needed typically

## Security Note

Files in this directory are accessible to n8n workflows. Do not store sensitive files here unless they're needed for workflow processing. Use n8n credentials for API keys and passwords instead.

---

For more information, see the main [README.md](../README.md) or [PLAN.md](../PLAN.md).
