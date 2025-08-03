// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

contract FreelanceEscrow {
    enum JobStatus { Open, Accepted, Completed, Approved, Cancelled }

    struct Job {
        string title;
        string description;
        uint amount;
        address payable client;
        address payable freelancer;
        JobStatus status;
    }

    uint public jobCount;
    mapping(uint => Job) public jobs;

    event JobPosted(uint jobId, address client, string title);
    event JobAccepted(uint jobId, address freelancer);
    event JobCompleted(uint jobId);
    event JobApproved(uint jobId);
    event FundsWithdrawn(uint jobId, address freelancer);

    function postJob(string memory title, string memory description) external payable {
        require(msg.value > 0, "Must fund the job upfront");

        jobs[jobCount] = Job({
            title: title,
            description: description,
            amount: msg.value,
            client: payable(msg.sender),
            freelancer: payable(address(0)),
            status: JobStatus.Open
        });

        emit JobPosted(jobCount, msg.sender, title);
        jobCount++;
    }

    function acceptJob(uint jobId) external {
        Job storage job = jobs[jobId];
        require(job.status == JobStatus.Open, "Job not open");
        require(msg.sender != job.client, "Client cannot accept their own job");

        job.freelancer = payable(msg.sender);
        job.status = JobStatus.Accepted;

        emit JobAccepted(jobId, msg.sender);
    }

    function markCompleted(uint jobId) external {
        Job storage job = jobs[jobId];
        require(msg.sender == job.freelancer, "Only freelancer can mark complete");
        require(job.status == JobStatus.Accepted, "Job not in progress");

        job.status = JobStatus.Completed;

        emit JobCompleted(jobId);
    }

    function approveCompletion(uint jobId) external {
        Job storage job = jobs[jobId];
        require(msg.sender == job.client, "Only client can approve");
        require(job.status == JobStatus.Completed, "Job not marked completed");

        job.status = JobStatus.Approved;
        job.freelancer.transfer(job.amount);

        emit JobApproved(jobId);
        emit FundsWithdrawn(jobId, job.freelancer);
    }

    function cancelJob(uint jobId) external {
        Job storage job = jobs[jobId];
        require(msg.sender == job.client, "Only client can cancel");
        require(job.status == JobStatus.Open, "Only open jobs can be cancelled");

        job.status = JobStatus.Cancelled;
        job.client.transfer(job.amount);
    }

    function getJob(uint jobId) external view returns (
        string memory, string memory, uint, address, address, JobStatus
    ) {
        Job storage job = jobs[jobId];
        return (
            job.title,
            job.description,
            job.amount,
            job.client,
            job.freelancer,
            job.status
        );
    }
}
