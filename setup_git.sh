#!/bin/bash
set -e

echo "Initializing Git repository..."
git init

echo "Checking for .gitignore..."
if [ ! -f .gitignore ]; then
    echo "Creating .gitignore..."
    cat <<EOT >> .gitignore
__pycache__/
*.py[cod]
venv/
.idea/
.vscode/
EOT
else
    echo ".gitignore already exists."
fi

echo "Adding files to staging..."
git add .

echo "Committing initial code..."
git commit -m "Initial commit: Trash Collector Microservice Boilerplate"

echo ""
echo "=========================================="
echo "Local repository setup complete!"
echo "=========================================="
echo ""
echo "NEXT STEPS (Manual Action Required):"
echo "1. Go to GitHub (https://github.com/new) and create a new repository named 'trash-collector'."
echo "2. Do NOT initialize it with a README, .gitignore, or License (we have them)."
echo "3. Run the following commands to push your code:"
echo ""
echo "   git branch -M main"
echo "   git remote add origin https://github.com/shayca61/trash-collector.git"
echo "   git push -u origin main"
echo ""
