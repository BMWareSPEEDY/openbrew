import sys
sys.path.append("/Users/ashishpaliwal/Library/Python/3.13/lib/python/site-packages")
try:
    from pbxproj import XcodeProject
except ImportError:
    print("Error: Could not import pbxproj")
    sys.exit(1)

project_path = 'OpenBrew.xcodeproj/project.pbxproj'
project = XcodeProject.load(project_path)

# Add files
files_to_add = [
    ('OpenBrew/Assets.xcassets', 'OpenBrew')
]

for file_path, tree in files_to_add:
    print(f"Adding {file_path}")
    project.add_file(file_path, force=False, target_name="OpenBrew")


project.save()
print("Files added and project saved.")
