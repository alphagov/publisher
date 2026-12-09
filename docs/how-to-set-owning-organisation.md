# How to set owning organisation for content

We have created rake tasks to give organisations access to specific content. So far this has been applied for HMRC only, but the tasks can be reused for any organisation.

To find the organisation ID (`org_content_id`), open the organisation's page on GOV.UK (for example, https://www.gov.uk/government/organisations/hm-revenue-customs). Use the GOV.UK browser extension to inspect the page and find the `content_id` value.

The owning organisation for an edition is stored in the Edition model's `owning_org_content_ids` field (which is an array).

There are two ways to run the rake tasks, depending on how many content items need updating:

- **Multiple content items:** use the bulk rake task with a CSV file.
- **Single content item:** use the `add_organisation_access` rake task through a Kubernetes JobRequest.

The two approaches use different methods because JobRequests cannot currently run jobs that require uploading a CSV file. JobRequests provide a peer-reviewed and audited way to run commands in Kubernetes. For CSV uploads, we need to use the existing process with a running pod.

## 1. Bulk access using a CSV file

When an organisation needs access to multiple pieces of content, we use the bulk rake task.

Once we have been provided with the list of URLs to tag on the "To do" tab of [this spreadsheet](https://beisgov.sharepoint.com/:x:/r/sites/GOVUK-Pub/Shared%20Documents/Mainstream/Mainstream%20Publisher/Mainstream%20content%20tagged%20to%20HMRC.xlsx?d=w6476a4589d3f44959fd32a43d53cffdf&csf=1&web=1&e=9obeCM5) (URLs should be for base path only), we can run the rake task.

For the example commands below, the file has been called `testing.csv` and is in the user's Downloads directory.

### To run the rake task

1. Download the provided file as `.csv` on your local machine.

2. Make sure you have assumed the fulladmin role and have access to the production Kubernetes cluster.

3. Run:

   ```bash
   kubectl get pods
   ```

4. Pick one of the pod names in the format `publisher-some-number` and use it in place of the `[pod-name]` placeholder in the following commands.

   Copy the CSV file to the pod:

   ```bash
   kubectl cp ~/Downloads/testing.csv [pod-name]:/tmp
   ```

   Run the rake task:

   ```bash
   kubectl exec [pod-name] -- rake "permissions:bulk_process_access_flags[/tmp/testing.csv,6667cce2-e809-4e21-ae09-cb0bdc1ddda3]"
   ```

5. Copy the log file to your local machine:

   ```bash
   kubectl cp -n apps [pod-name]:/tmp/permissions_rake_log.txt ~/Downloads/permissions_rake_prod.txt
   ```

6. Check the log file to confirm that all rows were processed successfully.

If all rows were processed successfully, we can inform the requester and move the list from the "To do" to "Done" tab.

## 2. Access for a single content item using a JobRequest

When an organisation needs access to just one content item, we can use the `add_organisation_access` rake task.

Unlike the bulk task, this does not require a CSV file. We pass the content ID and organisation ID directly as rake task arguments.

### To run the rake task

Use a Kubernetes JobRequest to run the task in production:

```bash
govuk-cli jobrequest create deployment/publisher -- rake 'add_organisation_access[document_content_id,org_content_id,log_file]'
```

Replace the placeholders with the actual document content ID, organisation content ID and log file argument.

Follow the [Kubernetes JobRequest User Guide](https://docs.publishing.service.gov.uk/kubernetes/job-requests/user-guide/) for instructions on creating, reviewing and running the JobRequest, and checking its logs.

Once the task has completed successfully, we can inform the requester that the organisation has been given access to the content.
